<?php

declare(strict_types=1);

$path = parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH);
if (in_array($path, ['/', '/site.css', '/site.js', '/dispatch.jpg'], true)) {
    return false;
}
header('X-Content-Type-Options: nosniff');
header('Cache-Control: no-store');
header('Content-Type: application/json');

function reply(mixed $value, int $status = 200): never
{
    http_response_code($status);
    echo json_encode($value, JSON_THROW_ON_ERROR);
    exit;
}

function field(array $body, string $key, int $max): string
{
    $value = $body[$key] ?? '';
    if (!is_string($value) || mb_strlen($value) > $max) {
        reply(['error' => "Invalid $key"], 422);
    }
    return trim($value);
}

$dir = getenv('DISPATCH_DATA') ?: __DIR__ . '/data';
try {
    if (!is_dir($dir) && !mkdir($dir, 0700, true)) {
        throw new RuntimeException('Storage unavailable');
    }
    $db = new PDO("sqlite:$dir/dispatch.sqlite");
    $db->exec("CREATE TABLE IF NOT EXISTS posts (
        id INTEGER PRIMARY KEY, kind TEXT, message TEXT, audio BLOB, created INTEGER, source TEXT
    ); CREATE TABLE IF NOT EXISTS scores (
        name TEXT PRIMARY KEY COLLATE NOCASE, score INTEGER, sector INTEGER
    ); CREATE TABLE IF NOT EXISTS limits (
        client TEXT PRIMARY KEY, minute INTEGER, count INTEGER
    )");
    // Build and OS of a report, as cartridgecode.com stores them; older local databases gain the columns.
    foreach (['build INTEGER', 'platform TEXT'] as $column) {
        try {
            $db->exec("ALTER TABLE posts ADD COLUMN $column");
        } catch (PDOException) {
        }
    }
    if ($_SERVER['REQUEST_METHOD'] === 'GET') {
        if ($path === '/api/board') {
            $kind = $_GET['kind'] ?? '';
            $cursor = max(0, (int)($_GET['before'] ?? PHP_INT_MAX));
            $query = $db->prepare("SELECT id,kind,message,created,source,build,platform,audio IS NOT NULL AS voice FROM posts
                WHERE id < ? AND (? = '' OR kind = ?) ORDER BY id DESC LIMIT 20");
            $query->execute([$cursor, $kind, $kind]);
            reply(['posts' => $query->fetchAll(PDO::FETCH_ASSOC),
                'scores' => $db->query('SELECT * FROM scores ORDER BY score DESC, sector DESC, name LIMIT 50')->fetchAll(PDO::FETCH_ASSOC)]);
        }
        if (preg_match('~^/api/voice/([0-9]+)$~', $path, $match)) {
            $query = $db->prepare('SELECT audio FROM posts WHERE id = ?');
            $query->execute([$match[1]]);
            $pcm = $query->fetchColumn();
            if ($pcm) {
                $n = strlen($pcm);
                header('Content-Type: audio/wav');
                header('Content-Length: ' . ($n + 44));
                echo 'RIFF' . pack('V', $n + 36) . 'WAVEfmt ' . pack('VvvVVvv', 16, 1, 1, 16000, 32000, 2, 16)
                    . 'data' . pack('V', $n) . $pcm;
                exit;
            }
        }
        if ($path === '/api/release') {
            reply(is_file("$dir/release.json") ? json_decode(file_get_contents("$dir/release.json")) : ['version' => 0]);
        }
        if (preg_match('~^/api/linux/([0-9]+)$~', $path, $match) && is_file("$dir/$match[1].x86_64")) {
            header('Content-Type: application/octet-stream');
            header('Content-Length: ' . filesize("$dir/$match[1].x86_64"));
            readfile("$dir/$match[1].x86_64");
            exit;
        }
    }
    if ($_SERVER['REQUEST_METHOD'] !== 'POST' || !in_array($path, ['/api/posts', '/api/scores'], true)) {
        reply(['error' => 'Not found'], 404);
    }
    if (explode(';', $_SERVER['CONTENT_TYPE'] ?? '')[0] !== 'application/json') {
        reply(['error' => 'JSON required'], 415);
    }
    $raw = file_get_contents('php://input', false, null, 0, 1300001);
    if (strlen($raw) > 1300000) {
        reply(['error' => 'Recording too large'], 413);
    }
    $body = json_decode($raw, true, 8);
    if (!is_array($body)) {
        reply(['error' => 'Invalid JSON'], 400);
    }
    $limit = $db->prepare('INSERT INTO limits VALUES (?, ?, 1) ON CONFLICT(client) DO UPDATE SET
        count = CASE WHEN minute = excluded.minute THEN count+1 ELSE 1 END, minute = excluded.minute RETURNING count');
    $limit->execute([hash('sha256', $_SERVER['REMOTE_ADDR']), intdiv(time(), 60)]);
    $count = $limit->fetchColumn();
    $limit->closeCursor();
    if ($count > 20) {
        reply(['error' => 'Please wait a minute'], 429);
    }
    if ($path === '/api/scores') {
        $name = field($body, 'name', 20);
        $score = $body['score'] ?? null;
        $sector = $body['sector'] ?? null;
        if ($name === '' || !is_int($score) || $score < 1 || $score > 100000000 || !is_int($sector) || $sector < 1 || $sector > 30) {
            reply(['error' => 'Invalid score'], 422);
        }
        $db->prepare('INSERT INTO scores VALUES (?, ?, ?) ON CONFLICT(name) DO UPDATE SET
            score = excluded.score, sector = excluded.sector WHERE excluded.score > scores.score')->execute([$name, $score, $sector]);
        reply(['ok' => true]);
    }
    $kind = field($body, 'kind', 10);
    $message = field($body, 'message', 1500);
    $audio = field($body, 'audio', 1280000);
    $pcm = base64_decode($audio, true);
    if (!in_array($kind, ['bug', 'feature'], true) || ($message === '' && $audio === '') || $pcm === false
        || strlen($pcm) % 2 || ($audio !== '' && strlen($pcm) < 3200)) {
        reply(['error' => 'Choose a category and add text or record up to 30 seconds'], 422);
    }
    $query = $db->prepare('INSERT INTO posts(kind,message,audio,created,source,build,platform) VALUES (?,?,?,?,?,?,?)');
    $query->bindValue(1, $kind);
    $query->bindValue(2, $message);
    $query->bindValue(3, $pcm === '' ? null : $pcm, $pcm === '' ? PDO::PARAM_NULL : PDO::PARAM_LOB);
    $query->bindValue(4, time());
    $query->bindValue(5, ($body['source'] ?? '') === 'game' ? 'game' : 'web');
    $build = $body['build'] ?? null;
    $query->bindValue(6, is_int($build) && $build > 0 ? $build : null, PDO::PARAM_INT);
    $platform = $body['platform'] ?? null;
    $query->bindValue(7, in_array($platform, ['Windows', 'macOS', 'Linux'], true) ? $platform : null);
    $query->execute();
    reply(['id' => (int)$db->lastInsertId()], 201);
} catch (Throwable $error) {
    error_log($error->getMessage());
    reply(['error' => 'Dispatch temporarily unavailable'], 503);
}
