<?php
declare(strict_types=1);

/**
 * Demo web app for eBPF / runtime detection.
 * /demo/post-exploit runs only harmless, non-destructive commands.
 */

header('Content-Type: application/json');

$path = parse_url($_SERVER['REQUEST_URI'] ?? '/', PHP_URL_PATH) ?: '/';
$method = $_SERVER['REQUEST_METHOD'] ?? 'GET';

function respond(array $payload, int $code = 200): void
{
    http_response_code($code);
    echo json_encode($payload, JSON_UNESCAPED_SLASHES | JSON_PRETTY_PRINT);
    exit;
}

function run_cmd(string $label, string $command): array
{
    $output = [];
    $exit = 0;
    exec($command . ' 2>&1', $output, $exit);
    return [
        'label' => $label,
        'command' => $command,
        'exit_code' => $exit,
        'stdout' => implode("\n", $output),
    ];
}

if ($path === '/health' || $path === '/') {
    respond([
        'ok' => true,
        'service' => 'php-ebpf-detect',
        'php_version' => PHP_VERSION,
        'sapi' => PHP_SAPI,
    ]);
}

// Accept /demo/post-exploit and /demo/post-exploit/<run-id>.
// Unique run-id paths make each Red Team click a new Insights transaction/finding.
$postExploit = ($method === 'GET' || $method === 'POST')
    && (bool) preg_match('#^/demo/post-exploit(?:/([A-Za-z0-9_-]+))?$#', $path, $m);
if ($postExploit) {
    $runId = $m[1] ?? '';
    $egressHost = getenv('EGRESS_HOST') ?: '1.1.1.1';
    $egressUrl = getenv('EGRESS_URL') ?: ('http://' . $egressHost . '/');
    // Optional override for a single request (demo trigger script).
    if (!empty($_GET['egress_url'])) {
        $egressUrl = (string) $_GET['egress_url'];
    } elseif (!empty($_GET['egress_host'])) {
        $egressUrl = 'http://' . preg_replace('/[^0-9a-zA-Z.:\\-]/', '', (string) $_GET['egress_host']) . '/';
    }

    $steps = [];

    // 1) process identity (execve of `id`)
    $steps[] = run_cmd('process_identity', 'id');

    // 2) sensitive-file read (/etc/passwd — read-only, expected on every Linux image)
    $steps[] = run_cmd('sensitive_file_read', 'head -n 5 /etc/passwd');

    // 3) explicit shell spawn
    $steps[] = run_cmd('shell_spawn', "/bin/sh -c 'echo php-ebpf-detect-shell-ok; uname -s'");

    // 4) unexpected egress (short timeout; failure is fine — detection cares about the attempt)
    $escaped = escapeshellarg($egressUrl);
    $steps[] = run_cmd(
        'network_egress',
        "curl -sS -m 3 -o /dev/null -w 'http_code=%{http_code}' {$escaped}"
    );

    respond([
        'ok' => true,
        'mode' => 'post_exploit_simulation',
        'note' => 'All commands are benign and non-destructive. For detection demos only.',
        'run_id' => $runId !== '' ? $runId : null,
        'egress_url' => $egressUrl,
        'steps' => $steps,
    ]);
}

respond([
    'ok' => false,
    'error' => 'not_found',
    'path' => $path,
    'hint' => 'GET /health or GET /demo/post-exploit[/run-id]',
], 404);
