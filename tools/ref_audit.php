<?php
// REF0: local, read-only PHP port of tools/ref_audit.mjs. PHP 7.4+.
// CLI: php tools/ref_audit.php [--json]
// Browser: serve tools/ locally, or place the repository under Apache htdocs.
declare(strict_types=1);

function refStrip(string $source): string {
    return preg_replace_callback('~"(?:[^"\r\n]|"")*"|/\*[\s\S]*?\*/|//[^\r\n]*|^[ \t]*rem(?:[ \t][^\r\n]*)?$~mi',
        static function ($m) {
            return $m[0][0] === '"' ? $m[0] : preg_replace('~[^\r\n]~', ' ', $m[0]);
        }, $source);
}

function refVisit(string $path, string $root, array &$files, array &$visited): void {
    $real = realpath($path);
    if ($real === false || !is_file($real)) {
        throw new RuntimeException('Missing include: ' . $path);
    }
    $name = str_replace('\\', '/', $real);
    $prefix = rtrim(str_replace('\\', '/', $root), '/') . '/';
    if (strncasecmp($name, $prefix, strlen($prefix)) !== 0 || strtolower(pathinfo($real, PATHINFO_EXTENSION)) !== 'agc') {
        throw new RuntimeException('Include outside AGK source root: ' . $path);
    }
    if (isset($visited[$real])) return;
    $visited[$real] = true;
    $source = file_get_contents($real);
    if ($source === false) throw new RuntimeException('Cannot read: ' . $real);
    $source = preg_replace('/^\xEF\xBB\xBF/', '', $source);
    $files[substr($name, strlen($prefix))] = refStrip($source);
    preg_match_all('~^\s*#(?:include|insert)[ \t]+"([^"]+)"~mi', $files[substr($name, strlen($prefix))], $includes);
    foreach ($includes[1] as $include) {
        refVisit(dirname($real) . DIRECTORY_SEPARATOR . $include, $root, $files, $visited);
    }
}

function refScan(array $files): array {
    $types = [];
    foreach ($files as $source) {
        preg_match_all('~^\s*type[ \t]+([a-z_]\w*)\b~mi', $source, $matches);
        foreach ($matches[1] as $type) $types[strtolower($type)] = true;
    }
    $report = ['files'=>count($files), 'functions'=>0, 'types'=>count($types),
        'referenceParameters'=>0, 'valueParameters'=>0, 'arrayParameters'=>0, 'issues'=>[], 'rows'=>[]];
    foreach ($files as $file=>$source) {
        foreach (preg_split('~\r?\n~', $source) as $index=>$line) {
            if (!preg_match('~^\s*function\b~i', $line)) continue;
            $report['functions']++;
            $loc = ['file'=>$file, 'line'=>$index+1];
            if (!preg_match('~^\s*function[ \t]+([a-z_]\w*)[ \t]*\(([^)]*)\)[ \t]*$~i', $line, $m)) {
                $report['issues'][] = $loc + ['reason'=>'Unparsed function declaration','text'=>$line];
                continue;
            }
            $args = []; $start=0; $depth=0;
            for ($i=0; $i<strlen($m[2]); $i++) {
                $c=$m[2][$i];
                if ($c==='[') $depth++;
                if ($c===']') $depth--;
                if ($c===',' && $depth===0) {
                    $args[]=substr($m[2],$start,$i-$start); $start=$i+1;
                }
            }
            $args[]=substr($m[2],$start);
            foreach ($args as $raw) {
                $arg=trim($raw);
                if ($arg==='') continue;
                if (!preg_match('~^([a-z_]\w*[$#]?)(?:[ \t]+(ref))?(?:[ \t]+as[ \t]+([a-z_]\w*))?([ \t]*(?:\[[^\]]*\][ \t]*)*)$~i', $arg, $p)) {
                    $report['issues'][]=$loc+['reason'=>'Unparsed parameter','text'=>$arg]; continue;
                }
                $type=strtolower($p[3] ?? '');
                $array=strpos($p[4] ?? '', '[')!==false;
                if ($type!=='' && !isset($types[$type]) && !in_array($type,['integer','float','string'],true)) {
                    $report['issues'][]=$loc+['reason'=>'Unknown type','text'=>$arg]; continue;
                }
                if (!$array && !isset($types[$type])) continue;
                $ref=($p[2] ?? '')!=='';
                if ($array) $report['arrayParameters']++;
                $report[$ref?'referenceParameters':'valueParameters']++;
                $report['rows'][]=$loc+['function'=>$m[1],'parameter'=>$p[1],'type'=>($p[3]??'')!==''?$p[3]:'implicit','array'=>$array,'ref'=>$ref];
            }
        }
    }
    return $report;
}

function h(string $s): string {return htmlspecialchars($s, ENT_QUOTES|ENT_SUBSTITUTE, 'UTF-8');}

$cli=PHP_SAPI==='cli';
if (!$cli && !in_array($_SERVER['REMOTE_ADDR']??'', ['127.0.0.1','::1','::ffff:127.0.0.1'],true)) {
    http_response_code(403); exit('Local access only.');
}
try {
    // Prefer the checked-in tools/ layout, then a PHP copy in the repository root.
    $root=false;
    foreach ([__DIR__.'/../source/sonec', __DIR__.'/source/sonec'] as $candidate) {
        $resolved=realpath($candidate);
        if ($resolved!==false && is_file($resolved.'/main.agc')) {
            $root=$resolved;
            break;
        }
    }
    if ($root===false) throw new RuntimeException('AGK entry not found: ../source/sonec/main.agc or source/sonec/main.agc');
    $files=[]; $visited=[];
    refVisit($root.'/main.agc',$root,$files,$visited);
    $report=refScan($files);
    foreach ($report['rows'] as &$row) $row['file']='source/sonec/'.$row['file'];
    unset($row);
    foreach ($report['issues'] as &$issue) $issue['file']='source/sonec/'.$issue['file'];
    unset($issue);
} catch (Throwable $e) {
    if ($cli) {fwrite(STDERR,$e->getMessage().PHP_EOL); exit(2);}
    http_response_code(500); header('Content-Type: text/plain; charset=UTF-8'); exit($e->getMessage());
}
$json=$cli?in_array('--json',$argv,true):($_GET['format']??'')==='json';
if ($json) {
    if (!$cli) header('Content-Type: application/json; charset=UTF-8');
    echo json_encode($report,JSON_PRETTY_PRINT|JSON_UNESCAPED_SLASHES|JSON_INVALID_UTF8_SUBSTITUTE).PHP_EOL;
    if ($cli && $report['issues']) exit(2);
    exit;
}
if ($cli) {
    echo 'AGK REF inventory: '.$report['files'].' files, '.$report['functions'].' functions, '.$report['types'].' declared types'.PHP_EOL;
    echo 'REF: '.$report['referenceParameters'].' | by value: '.$report['valueParameters'].' | arrays: '.$report['arrayParameters'].PHP_EOL;
    foreach ($report['rows'] as $r) if (!$r['ref']) echo $r['file'].':'.$r['line'].' '.$r['function'].'('.$r['parameter'].' as '.$r['type'].($r['array']?'[]':'').')'.PHP_EOL;
    foreach ($report['issues'] as $i) fwrite(STDERR,$i['file'].':'.$i['line'].' '.$i['reason'].': '.$i['text'].PHP_EOL);
    exit($report['issues']?2:0);
}
header('Content-Type: text/html; charset=UTF-8');
$values=array_values(array_filter($report['rows'],static function($r){return !$r['ref'];}));
$groups=[];
foreach ($values as $r) {$key=$r['type'].($r['array']?'[]':''); $groups[$key]=($groups[$key]??0)+1;}
arsort($groups);
?>
<!doctype html>
<html lang="de"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>SonecBot | REF-Audit</title>
<style>
body{font:15px system-ui,sans-serif;background:#101820;color:#e5edf5;margin:0 auto;padding:24px;max-width:1200px}h1{color:#8fddc5;margin-bottom:6px}p{line-height:1.55}.stats{display:grid;grid-template-columns:repeat(auto-fit,minmax(145px,1fr));gap:10px}.stat{background:#1b2935;padding:16px;border-radius:8px}.stat b{display:block;font-size:26px;margin-top:8px}a{color:#8fddc5}input{padding:10px;border:1px solid #536576;border-radius:5px;background:#1b2935;color:white;width:min(90%,420px)}table{border-collapse:collapse;width:100%;margin-top:12px}th,td{text-align:left;padding:9px;border-bottom:1px solid #344656;overflow-wrap:anywhere}th{color:#8fddc5}.scroll{overflow:auto}.warn{color:#ffc480}.muted{color:#acbdca}code{color:#a8e4ed}
</style></head><body>
<h1>SonecBot | REF-Audit</h1>
<p class="muted">Lokale statische Quellcodepruefung des aktiven Include-Baums. Keine Aenderung am Spielcode.</p>
<div class="stats">
<?php foreach (['files'=>'Dateien','functions'=>'Funktionen','types'=>'Types','referenceParameters'=>'REF-Parameter','valueParameters'=>'Wertuebergaben','arrayParameters'=>'Arrayparameter','issues'=>'Parserhinweise'] as $key=>$label): ?>
<div class="stat"><?=h($label)?><b><?=is_array($report[$key])?count($report[$key]):$report[$key]?></b></div>
<?php endforeach; ?>
</div>
<p><a href="?format=json">Vollstaendiger JSON-Bericht</a> | <a href="ref_audit.php">Neu scannen</a></p>
<p>Wertuebergaben sind Pruefkandidaten, keine automatisch bestaetigten Fehler. Lokale Kopien koennen beabsichtigt sein.</p>
<?php if ($report['issues']): ?><h2 class="warn">Parserhinweise</h2><ul><?php foreach ($report['issues'] as $i): ?><li><?=h($i['file'].':'.$i['line'].' '.$i['reason'].': '.$i['text'])?></li><?php endforeach;?></ul><?php endif;?>
<h2>Nach Typ</h2><p><?php foreach ($groups as $type=>$count): ?><code><?=h($type)?></code> <?=$count?> &nbsp; <?php endforeach; ?></p>
<h2>Wertuebergaben <span id="count" class="muted"><?=count($values)?></span></h2>
<label for="filter">Datei, Funktion, Parameter oder Typ filtern:</label><br><input id="filter" type="search" placeholder="z. B. TPosition oder Collision">
<div class="scroll"><table><thead><tr><th>Datei</th><th>Zeile</th><th>Funktion</th><th>Parameter</th><th>Typ</th></tr></thead><tbody id="rows">
<?php foreach ($values as $r): ?><tr><td><?=h($r['file'])?></td><td><?=$r['line']?></td><td><?=h($r['function'])?></td><td><?=h($r['parameter'])?></td><td><?=h($r['type'].($r['array']?'[]':''))?></td></tr><?php endforeach;?>
</tbody></table></div>
<script>const f=document.getElementById('filter');f.addEventListener('input',()=>{let n=0;for(const r of document.querySelectorAll('#rows tr')){r.hidden=!r.textContent.toLowerCase().includes(f.value.toLowerCase());if(!r.hidden)n++;}document.getElementById('count').textContent=n;});</script>
</body></html>
