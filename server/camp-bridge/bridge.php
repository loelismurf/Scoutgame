<?php
// Scoutgame-Brücke zu eCamp (Block E, Entscheidung E-036).
//
// Läuft als eigener Docker-Dienst neben eCamp (server/docker-compose.yml) und ist der EINZIGE Weg vom
// Godot-Spielserver zu eCamp. Spieler-Programme (Clients) kennen weder diese Adresse noch den Schlüssel.
//
// Die Brücke macht nur, was die eCamp-API nicht oder nur langsam kann (der «schnelle Zugang»):
//   GET  /ping                     → «pong» (Gesundheitsprüfung von Docker, ohne Schlüssel)
//   GET  /health                   → läuft eCamp?
//   POST /accounts/token           → pseudonymes eCamp-Konto zu einem Spielkonto (anlegen + anmelden)
//   GET  /camps?user=/users/<id>   → Lager, in denen ein Konto mitplant
//   GET  /camps/<id>/snapshot      → ein ganzes Lager in EINEM Aufruf (statt 8+ API-Aufrufen)
//   *    /api/<pfad>               → unverändert an die eCamp-API weiterreichen (Schreiben geht hier durch,
//                                    damit eCamp selbst Rechte und Regeln prüft)
//
// Alle Anfragen ausser /ping brauchen den Kopf «X-Scoutgame-Key» (BRIDGE_KEY aus server/.env).
// Eigener Code, kein eCamp-Code (eCamp ist AGPL). Die eCamp-Tabellen werden gelesen; geschrieben wird
// direkt nur beim Anlegen pseudonymer Konten (eCamp verlangt sonst E-Mail-Aktivierung und reCAPTCHA).

declare(strict_types=1);

const ACCOUNT_DOMAIN = 'scoutgame.invalid';
const TOKEN_LIFETIME_SECONDS = 43200; // eCamp: AUTHENTICATION_TOKEN_TTL (12 Stunden)

$path = parse_url($_SERVER['REQUEST_URI'] ?? '/', PHP_URL_PATH) ?: '/';
$method = $_SERVER['REQUEST_METHOD'] ?? 'GET';

if ($path === '/ping') {
    echo 'pong';
    exit;
}

$key = getenv('BRIDGE_KEY') ?: '';
if ($key === '' || !hash_equals($key, $_SERVER['HTTP_X_SCOUTGAME_KEY'] ?? '')) {
    answer(401, ['error' => 'Schlüssel fehlt oder falsch.']);
}

try {
    if ($path === '/health' && $method === 'GET') {
        $status = ecamp_request('GET', '/', null, [])['status'];
        answer(200, ['ok' => $status === 200, 'ecamp_status' => $status]);
    }
    if ($path === '/accounts/token' && $method === 'POST') {
        answer(200, account_token(read_json()));
    }
    if ($path === '/camps' && $method === 'GET') {
        answer(200, ['camps' => camps_of_user((string) ($_GET['user'] ?? ''))]);
    }
    if (preg_match('#^/camps/([0-9a-f]{12})/snapshot$#', $path, $match) && $method === 'GET') {
        $snapshot = camp_snapshot($match[1]);
        answer($snapshot === null ? 404 : 200, $snapshot ?? ['error' => 'Lager nicht gefunden.']);
    }
    if (str_starts_with($path, '/api/')) {
        proxy_to_ecamp(substr($_SERVER['REQUEST_URI'], 4), $method);
    }
    answer(404, ['error' => 'Unbekannte Adresse.']);
} catch (Throwable $error) {
    error_log('camp-bridge: ' . $error->getMessage());
    answer(500, ['error' => 'Fehler in der Brücke.']);
}


// ---------------------------------------------------------------------------------------------
// Pseudonyme Konten
// ---------------------------------------------------------------------------------------------

/**
 * Zu einem Spielkonto (Konto-ID des Spielservers) das eCamp-Konto suchen oder anlegen und anmelden.
 * Eingabe: {player: Konto-ID, name: Anzeigename im Spiel}. Ausgabe: {user, token, expires_in}.
 * Das Konto hat keine echte E-Mail (spieler-…@scoutgame.invalid) und ist sofort aktiv.
 */
function account_token(array $input): array {
    $player = (string) ($input['player'] ?? '');
    if (!preg_match('/^[A-Za-z0-9_-]{1,64}$/', $player)) {
        answer(400, ['error' => 'Ungültige Konto-ID.']);
    }
    $name = clean_name((string) ($input['name'] ?? ''));
    $db = db();
    ensure_bridge_tables($db);
    $row = $db->prepare('SELECT user_id, email, password FROM scoutgame.account WHERE player_key = ?');
    $row->execute([$player]);
    $account = $row->fetch(PDO::FETCH_ASSOC);
    if ($account === false) {
        $account = create_account($db, $player, $name);
    } elseif ($name !== '') {
        $update = $db->prepare('UPDATE profile SET nickname = ?, updatetime = now()
            WHERE id = (SELECT profileid FROM "user" WHERE id = ?)');
        $update->execute([$name, $account['user_id']]);
    }
    $login = ecamp_request('POST', '/authentication_token',
        json_encode(['identifier' => $account['email'], 'password' => $account['password']]),
        ['Content-Type: application/json']);
    $prefix = getenv('ECAMP_COOKIE_PREFIX') ?: '';
    $head = $login['cookies'][$prefix . 'jwt_hp'] ?? '';
    $signature = $login['cookies'][$prefix . 'jwt_s'] ?? '';
    if ($login['status'] !== 204 || $head === '' || $signature === '') {
        error_log('camp-bridge: Anmeldung fehlgeschlagen, Status ' . $login['status']);
        answer(502, ['error' => 'eCamp-Anmeldung fehlgeschlagen.']);
    }
    return ['user' => '/users/' . $account['user_id'], 'token' => $head . '.' . $signature,
        'expires_in' => TOKEN_LIFETIME_SECONDS];
}


function create_account(PDO $db, string $player, string $name): array {
    $user_id = new_id();
    $profile_id = new_id();
    $email = 'spieler-' . substr(hash('sha256', $player), 0, 12) . '@' . ACCOUNT_DOMAIN;
    $password = bin2hex(random_bytes(24));
    $db->beginTransaction();
    $db->prepare('INSERT INTO profile (id, email, nickname, language, roles, createtime, updatetime)
        VALUES (?, ?, ?, ?, ?, now(), now())')
        ->execute([$profile_id, $email, $name !== '' ? $name : 'Pfadi', 'de', '["ROLE_USER"]']);
    $db->prepare('INSERT INTO "user" (id, state, password, createtime, updatetime, profileid)
        VALUES (?, ?, ?, now(), now(), ?)')
        ->execute([$user_id, 'activated', password_hash($password, PASSWORD_BCRYPT, ['cost' => 13]), $profile_id]);
    $db->prepare('INSERT INTO scoutgame.account (player_key, user_id, email, password, created)
        VALUES (?, ?, ?, ?, now())')
        ->execute([$player, $user_id, $email, $password]);
    $db->commit();
    return ['user_id' => $user_id, 'email' => $email, 'password' => $password];
}


// Eigene Tabelle der Brücke im eigenen Schema «scoutgame» – eCamp-Tabellen bleiben unverändert.
function ensure_bridge_tables(PDO $db): void {
    $db->exec('CREATE SCHEMA IF NOT EXISTS scoutgame');
    $db->exec('CREATE TABLE IF NOT EXISTS scoutgame.account (
        player_key text PRIMARY KEY, user_id varchar(16) NOT NULL, email text NOT NULL,
        password text NOT NULL, created timestamp NOT NULL)');
}


// ---------------------------------------------------------------------------------------------
// Lager lesen (schneller Zugang)
// ---------------------------------------------------------------------------------------------

function camps_of_user(string $user_iri): array {
    if (!preg_match('#^/users/([0-9a-f]{12})$#', $user_iri, $match)) {
        answer(400, ['error' => 'Parameter user=/users/<id> fehlt.']);
    }
    $query = db()->prepare('SELECT c.id, c.title, c.motto, c.updatetime FROM camp c
        JOIN camp_collaboration cc ON cc.campid = c.id
        WHERE cc.userid = ? AND cc.status = ? ORDER BY c.updatetime DESC');
    $query->execute([$match[1], 'established']);
    $camps = [];
    foreach ($query->fetchAll(PDO::FETCH_ASSOC) as $row) {
        $camps[] = ['id' => $row['id'], 'title' => $row['title'], 'motto' => (string) $row['motto'],
            'updated' => $row['updatetime']];
    }
    return $camps;
}


/**
 * Ein ganzes Lager in einer Antwort, in eCamp-Begriffen (die Umwandlung ins Spiel macht camp_mapper.gd).
 * Zeiten der Programmblöcke: Minuten ab Beginn des Lagerabschnitts (wie eCamp sie speichert).
 * Material gehört zu der Aktivität, in deren Inhaltsbaum der Materialknoten liegt.
 */
function camp_snapshot(string $camp_id): ?array {
    $db = db();
    $camp = fetch_all($db, 'SELECT id, title, shorttitle, motto, addressname, isprototype, updatetime
        FROM camp WHERE id = ?', [$camp_id]);
    if ($camp === []) {
        return null;
    }
    $periods = fetch_all($db, 'SELECT id, description, start, "end" FROM period WHERE campid = ?
        ORDER BY start', [$camp_id]);
    $categories = fetch_all($db, 'SELECT id, short, name, color FROM category WHERE campid = ?
        ORDER BY short', [$camp_id]);
    $activities = fetch_all($db, 'SELECT a.id, a.title, a.location, a.categoryid FROM activity a
        WHERE a.campid = ? ORDER BY a.createtime', [$camp_id]);
    $entries = fetch_all($db, 'SELECT s.id, s.activityid, s.periodid, s.startoffset, s.endoffset
        FROM schedule_entry s JOIN period p ON p.id = s.periodid WHERE p.campid = ?
        ORDER BY p.start, s.startoffset', [$camp_id]);
    $material = fetch_all($db, 'SELECT mi.id, mi.article, mi.quantity, mi.unit, mi.periodid, a.id AS activityid
        FROM material_item mi
        LEFT JOIN content_node cn ON cn.id = mi.materialnodeid
        LEFT JOIN activity a ON a.rootcontentnodeid = cn.rootid
        WHERE mi.campid = ? ORDER BY mi.createtime', [$camp_id]);
    $collaborations = fetch_all($db, 'SELECT id, userid, role, status FROM camp_collaboration WHERE campid = ?',
        [$camp_id]);

    $c = $camp[0];
    return [
        'camp' => ['id' => $c['id'], 'title' => $c['title'], 'shortTitle' => (string) $c['shorttitle'],
            'motto' => (string) $c['motto'], 'addressName' => (string) $c['addressname'],
            'isPrototype' => (bool) $c['isprototype'], 'updated' => $c['updatetime']],
        'periods' => array_map(fn($p) => ['id' => $p['id'], 'description' => (string) $p['description'],
            'start' => $p['start'], 'end' => $p['end']], $periods),
        'categories' => array_map(fn($k) => ['id' => $k['id'], 'short' => $k['short'], 'name' => $k['name'],
            'color' => $k['color']], $categories),
        'activities' => array_map(fn($a) => ['id' => $a['id'], 'title' => $a['title'],
            'location' => (string) $a['location'], 'category' => $a['categoryid']], $activities),
        'scheduleEntries' => array_map(fn($s) => ['id' => $s['id'], 'activity' => $s['activityid'],
            'period' => $s['periodid'], 'startOffset' => (int) $s['startoffset'],
            'endOffset' => (int) $s['endoffset']], $entries),
        'materialItems' => array_map(fn($m) => ['id' => $m['id'], 'article' => $m['article'],
            'quantity' => $m['quantity'] === null ? null : (float) $m['quantity'], 'unit' => (string) $m['unit'],
            'period' => $m['periodid'], 'activity' => $m['activityid']], $material),
        'collaborations' => array_map(fn($k) => ['id' => $k['id'],
            'user' => $k['userid'] === null ? null : '/users/' . $k['userid'], 'role' => $k['role'],
            'status' => $k['status']], $collaborations),
    ];
}


// ---------------------------------------------------------------------------------------------
// Weiterreichen an die eCamp-API
// ---------------------------------------------------------------------------------------------

function proxy_to_ecamp(string $uri, string $method): void {
    $headers = [];
    foreach (['HTTP_AUTHORIZATION' => 'Authorization', 'CONTENT_TYPE' => 'Content-Type',
            'HTTP_ACCEPT' => 'Accept'] as $server_key => $header) {
        if (!empty($_SERVER[$server_key])) {
            $headers[] = $header . ': ' . $_SERVER[$server_key];
        }
    }
    $body = in_array($method, ['POST', 'PUT', 'PATCH'], true) ? file_get_contents('php://input') : null;
    $result = ecamp_request($method, $uri, $body, $headers);
    // Leere Antworten (z. B. «204 No Content» nach DELETE) als «200» mit «{}» weitergeben: Eine Antwort
    // ganz ohne Inhalt meldet Godots HTTPRequest hier als Verbindungsfehler.
    $body = $result['body'];
    $status = $result['status'];
    if ($body === '') {
        $body = '{}';
        $status = $status === 204 ? 200 : $status;
    }
    http_response_code($status);
    header('Content-Type: ' . ($result['content_type'] ?: 'application/json'));
    echo $body;
    exit;
}


/** HTTP-Anfrage an die eCamp-API im internen Docker-Netz. */
function ecamp_request(string $method, string $uri, ?string $body, array $headers): array {
    $cookies = [];
    $curl = curl_init(rtrim(getenv('ECAMP_API_URL') ?: 'http://api:3001', '/') . $uri);
    curl_setopt_array($curl, [
        CURLOPT_CUSTOMREQUEST => $method,
        CURLOPT_RETURNTRANSFER => true,
        CURLOPT_HTTPHEADER => $headers,
        CURLOPT_TIMEOUT => 20,
        CURLOPT_HEADERFUNCTION => function ($handle, string $line) use (&$cookies): int {
            if (preg_match('/^Set-Cookie:\s*([^=]+)=([^;]*)/i', $line, $match)) {
                $cookies[trim($match[1])] = $match[2];
            }
            return strlen($line);
        },
    ]);
    if ($body !== null) {
        curl_setopt($curl, CURLOPT_POSTFIELDS, $body);
    }
    $response = curl_exec($curl);
    $status = (int) curl_getinfo($curl, CURLINFO_RESPONSE_CODE);
    $content_type = (string) curl_getinfo($curl, CURLINFO_CONTENT_TYPE);
    return ['status' => $response === false ? 0 : $status, 'body' => $response === false ? '' : $response,
        'content_type' => $content_type, 'cookies' => $cookies];
}


// ---------------------------------------------------------------------------------------------
// Hilfen
// ---------------------------------------------------------------------------------------------

function db(): PDO {
    static $db = null;
    if ($db === null) {
        $db = new PDO(getenv('DB_DSN'), getenv('DB_USER'), getenv('DB_PASSWORD'),
            [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]);
    }
    return $db;
}


function fetch_all(PDO $db, string $sql, array $params): array {
    $query = $db->prepare($sql);
    $query->execute($params);
    return $query->fetchAll(PDO::FETCH_ASSOC);
}


// IDs wie eCamp sie vergibt: 12 Zeichen hexadezimal.
function new_id(): string {
    return bin2hex(random_bytes(6));
}


// Anzeigename: der (vom Spielserver schon gefilterte) Spielname, kurz und ohne Steuerzeichen.
function clean_name(string $name): string {
    $name = preg_replace('/[\x00-\x1F\x7F]/u', '', $name) ?? '';
    return mb_substr(trim($name), 0, 32);
}


function read_json(): array {
    $data = json_decode(file_get_contents('php://input') ?: '', true);
    return is_array($data) ? $data : [];
}


function answer(int $status, array $data): never {
    http_response_code($status);
    header('Content-Type: application/json; charset=utf-8');
    echo json_encode($data, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
    exit;
}
