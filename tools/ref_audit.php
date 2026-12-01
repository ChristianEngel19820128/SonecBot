<?php
// AGK Static Code Analyzer - local, read-only, PHP 7.4+ (no dependencies).
// Default: source/main.agc, relative to this file (or repository root when in tools/).
// CLI: php ref_audit.php [--source=source/MyGame] [--json]
declare(strict_types=1);
const DEFAULT_SOURCE = 'source';
function clean(string $s, bool $strings=false): string {
    return preg_replace_callback('~"(?:[^"\r\n]|"")*"|/\*[\s\S]*?\*/|//[^\r\n]*|^[ \t]*rem(?:[ \t][^\r\n]*)?$~mi',
        static function($m) use($strings) {return $m[0][0]==='"' && !$strings ? $m[0] : preg_replace('~[^\r\n]~',' ',$m[0]);},$s);
}
function slash(string $s): string {return str_replace('\\','/',$s);}
function inside(string $path,string $root): bool {
    $p=slash($path); $r=rtrim(slash($root),'/');
    if (DIRECTORY_SEPARATOR==='\\') {$p=strtolower($p);$r=strtolower($r);}
    return $p===$r || strpos($p,$r.'/')===0;
}
function resolveSource(string $base,string $requested): array {
    $requested=trim(slash($requested),'/');
    if ($requested==='' || preg_match('~(?:^|/)\.\.(?:/|$)|[:\x00-\x1f]~',$requested)) throw new RuntimeException('Use a relative source folder, e.g. source/MyGame.');
    $root=realpath($base.'/'.$requested);
    if ($root===false || !is_dir($root) || !inside($root,$base)) throw new RuntimeException('Source folder not found or outside the local project directory.');
    if (!is_file($root.'/main.agc')) {
        $matches=[];
        foreach (glob($root.'/*/main.agc')?:[] as $entry) {$d=realpath(dirname($entry));if ($d!==false && inside($d,$root)) $matches[$d]=true;}
        if (count($matches)!==1) throw new RuntimeException('No unique main.agc found. Enter the exact project subfolder.');
        $root=array_key_first($matches);
    }
    return [$root,substr(slash($root),strlen(rtrim(slash($base),'/'))+1)];
}
function visit(string $path,string $root,array &$files,array &$edges,array &$issues,?array $from=null): void {
    $real=realpath($path);
    if ($real===false || !is_file($real) || !inside($real,$root) || strtolower(pathinfo($real,PATHINFO_EXTENSION))!=='agc') {
        $issues[]=($from??['file'=>'main.agc','line'=>0])+['reason'=>'Missing or out-of-root AGC include','text'=>basename($path)];return;
    }
    $name=substr(slash($real),strlen(rtrim(slash($root),'/'))+1);
    if ($from!==null) $edges[]=$from+['target'=>$name];
    if (isset($files[$name])) return;
    $source=file_get_contents($real);
    if ($source===false) {$issues[]=['file'=>$name,'line'=>0,'reason'=>'Unreadable source','text'=>''];return;}
    $files[$name]=clean(preg_replace('/^\xEF\xBB\xBF/','',$source));
    foreach (preg_split('~\r?\n~',$files[$name]) as $i=>$line) if (preg_match('~^\s*#(?:include|insert)[ \t]+"([^"]+)"~i',$line,$m)) visit(dirname($real).'/'.slash($m[1]),$root,$files,$edges,$issues,['file'=>$name,'line'=>$i+1]);
}
function splitTop(string $s): array {
    $out=[];$start=0;$b=0;$p=0;
    for($i=0;$i<strlen($s);$i++) {$c=$s[$i];if($c==='[')$b++;elseif($c===']')$b--;elseif($c==='(')$p++;elseif($c===')')$p--;elseif($c===','&&$b===0&&$p===0){$out[]=trim(substr($s,$start,$i-$start));$start=$i+1;}}
    $out[]=trim(substr($s,$start));return $out;
}
function bounds(string $s): array {
    $out=[];$s=ltrim($s);
    while(isset($s[0])&&$s[0]==='['){$d=1;$i=1;for(;$i<strlen($s)&&$d;$i++){if($s[$i]==='[')$d++;elseif($s[$i]===']')$d--;}
        if($d) return ['?'];$out=array_merge($out,splitTop(substr($s,1,$i-2)));$s=ltrim(substr($s,$i));}
    return $out;
}
// Deliberately limited integer arithmetic: no eval, no runtime expressions.
function intExpr(string $s,array $constants,array $seen=[]): ?int {
    $s=preg_replace('~\s+~','',strtolower($s));
    if(strlen($s)>256||count($seen)>32||!preg_match('~^[a-z0-9_+*()\-]+$~',$s)) return null;
    preg_match_all('~\d+|[a-z_]\w*|[+*()\-]~',$s,$m);$t=$m[0];$i=0;if(implode('',$t)!==$s)return null;
    $atom=$product=$sum=null;
    $atom=static function()use(&$atom,&$sum,&$i,$t,$constants,$seen){$v=$t[$i++]??'';if($v==='+'||$v==='-'){$n=$atom();return $n===null?null:($v==='-'?-$n:$n);}if($v==='('){$n=$sum();return ($t[$i++]??'')===')'?$n:null;}if(ctype_digit($v))return strlen($v)<=10?(int)$v:null;if(isset($constants[$v])&&!isset($seen[$v]))return intExpr($constants[$v],$constants,$seen+[$v=>true]);return null;};
    $product=static function()use(&$atom,&$i,$t){$n=$atom();while(($t[$i]??'')==='*'){$i++;$v=$atom();if($n===null||$v===null)return null;$n*=$v;if(!is_int($n)||abs($n)>2147483647)return null;}return $n;};
    $sum=static function()use(&$product,&$i,$t){$n=$product();while(in_array($t[$i]??'',['+','-'],true)){$op=$t[$i++];$v=$product();if($n===null||$v===null)return null;$n=$op==='+'?$n+$v:$n-$v;if(!is_int($n)||abs($n)>2147483647)return null;}return $n;};
    $v=$sum();return $i===count($t)&&$v!==null&&abs($v)<=2147483647?$v:null;
}
function elementCount(array $b,array $constants): ?int {
    $n=1;$unknown=false;
    foreach($b as $expr){$v=$expr===''?-1:intExpr($expr,$constants);if($v===null||$v< -1){$unknown=true;continue;}if($v===-1)return 0;$n*=($v+1);if(!is_int($n)||$n>1e12)return null;}
    return $unknown?null:$n;
}
function declaration(string $s): ?array {
    $s=trim($s);$scope='';
    if(preg_match('~^(global|local|dim)[ \t]+(.*)$~i',$s,$m)){$scope=strtolower($m[1]);$s=$m[2];}
    if(!preg_match('~^([a-z_]\w*[$#]?)(?:[ \t]+as[ \t]+([a-z_]\w*))?\s*(.*)$~i',$s,$m))return null;
    $name=$m[1];$type=strtolower($m[2]??'');$tail=$m[3];$b=bounds($tail);
    if($type===''&&$b&&preg_match('~^\s*(?:\[[^\]]*\]\s*)+[ \t]*as[ \t]+([a-z_]\w*)\b~i',$tail,$q))$type=strtolower($q[1]);
    if($type===''&&$scope==='')return null;
    if($type!==''&&$tail!==''&&$tail[0]!=='['&&$tail[0]!=='=')return null;
    if($type===''&&$tail!==''&&$tail[0]!=='['&&$tail[0]!=='=')return null;
    if($type==='')$type=substr($name,-1)==='$'?'string':(substr($name,-1)==='#'?'float':'integer');
    return ['name'=>$name,'type'=>$type,'bounds'=>$b,'scope'=>$scope];
}
function payload(string $type,array $types,array $constants,array &$memo,array $active=[]): array {
    if(in_array($type,['integer','float'],true))return ['bytes'=>4,'complete'=>true,'depth'=>0];
    if(isset($memo[$type]))return $memo[$type];
    if(isset($active[$type]))throw new RuntimeException('Cyclic type definition: '.$type);
    if(!isset($types[$type]))return ['bytes'=>0,'complete'=>false,'depth'=>0];
    $bytes=0;$complete=true;$depth=1;
    foreach($types[$type]['members'] as $m){$p=payload($m['type'],$types,$constants,$memo,$active+[$type=>true]);$n=elementCount($m['bounds'],$constants);$depth=max($depth,1+$p['depth']);if($n===null){$complete=false;continue;}if($n>0&&!$p['complete'])$complete=false;$v=$p['bytes']*$n;if(!is_int($v)||!is_int($bytes+$v)){$complete=false;continue;}$bytes+=$v;}
    return $memo[$type]=['bytes'=>$bytes,'complete'=>$complete,'depth'=>$depth];
}
function hint(array &$h,string $rule,array $loc): void {$h[$rule][]=$loc;}
function scan(array $files,array $edges,array $issues): array {
    $types=[];$constants=[];$functions=[];$vars=[];$rows=[];$hints=[];$declarationHints=[];$calls=[];$returns=[];$symbols=[];$globals=[];
    foreach($files as $file=>$src)foreach(preg_split('~\r?\n~',$src) as $i=>$line){
        if(preg_match('~^\s*type[ \t]+([a-z_]\w*)\b~i',$line,$m))$types[strtolower($m[1])]=['name'=>$m[1],'file'=>$file,'line'=>$i+1,'members'=>[]];
        if(preg_match('~^\s*#constant[ \t]+([a-z_]\w*)[ \t]+(.+)$~i',$line,$m))$constants[strtolower($m[1])]=trim($m[2]);
    }
    $ref=0;$value=0;$arrayParams=0;$functionCount=0;
    foreach($files as $file=>$src){$owner=null;$fn=null;$loop=0;
        foreach(preg_split('~\r?\n~',clean($src,true)) as $i=>$line){$s=trim($line);$loc=['file'=>$file,'line'=>$i+1];if($s==='')continue;
            if(preg_match('~^type[ \t]+([a-z_]\w*)\b~i',$s,$m)){$owner=strtolower($m[1]);continue;}
            if(preg_match('~^endtype\b~i',$s)){$owner=null;continue;}
            if(preg_match('~^function\b~i',$s)){$functionCount++;$loop=0;$fn=null;
                if(!preg_match('~^function[ \t]+([a-z_]\w*)[ \t]*\(([^)]*)\)[ \t]*$~i',$s,$m)){$issues[]=$loc+['reason'=>'Unparsed function declaration','text'=>$s];continue;}
                $fn=strtolower($m[1]);$functions[$fn]=$loc+['name'=>$m[1],'lines'=>1,'callSites'=>0,'returns'=>[],'unresolvedReturns'=>0];$symbols[$fn]=[];
                foreach(splitTop($m[2]) as $arg){if($arg==='')continue;
                    if(!preg_match('~^([a-z_]\w*[$#]?)(?:[ \t]+(ref))?(?:[ \t]+as[ \t]+([a-z_]\w*))?([ \t]*(?:\[[^\]]*\][ \t]*)*)$~i',$arg,$p)){$issues[]=$loc+['reason'=>'Unparsed parameter','text'=>$arg];continue;}
                    $type=strtolower($p[3]??'');$arr=strpos($p[4]??'','[')!==false;$isRef=($p[2]??'')!=='';
                    $symbols[$fn][strtolower($p[1])]=$type.($arr?'[]':'');
                    if($type!==''&&!isset($types[$type])&&!in_array($type,['integer','float','string'],true)){$issues[]=$loc+['reason'=>'Unknown parameter type','text'=>$arg];continue;}
                    if(!$arr&&!isset($types[$type]))continue;if($arr)$arrayParams++;if($isRef)$ref++;else{$value++;hint($hints,'value',$loc+['text'=>$m[1].': '.$arg]);}
                    $rows[]=$loc+['function'=>$m[1],'parameter'=>$p[1],'type'=>$p[3]??'','array'=>$arr,'ref'=>$isRef];
                }continue;
            }
            if(preg_match_all('~(?<![\w.])([a-z_]\w*)\s*\(~i',$s,$m))foreach($m[1] as $name){$key=strtolower($name);$calls[$key]=($calls[$key]??0)+1;}
            if($fn!==null&&preg_match('~^(endfunction|exitfunction)\b\s*(.*)$~i',$s,$m)){if(trim($m[2])!=='')$returns[$fn][]=$loc+['text'=>trim($m[2])];if(strtolower($m[1])==='endfunction'){$functions[$fn]['lines']=$i+2-$functions[$fn]['line'];$fn=null;$loop=0;}continue;}
            if($fn!==null&&preg_match('~\bthen\s+exitfunction\b\s*(.+)$~i',$s,$m))$returns[$fn][]=$loc+['text'=>trim($m[1])];
            $d=declaration($s);
            if($owner!==null){if($d===null){$issues[]=$loc+['reason'=>'Unparsed type member','text'=>$s];}else{$types[$owner]['members'][]=$loc+$d;if(!isset($types[$d['type']])&&!in_array($d['type'],['integer','float','string'],true))$issues[]=$loc+['reason'=>'Unknown member type','text'=>$s];}continue;}
            if($d===null&&preg_match('~^(?:global|local|dim)\b~i',$s))$declarationHints[]=$loc+['reason'=>'Unsupported variable declaration','text'=>$s];
            if($d!==null){$scope=$d['scope']==='global'||$fn===null?'global':($d['scope']==='dim'?'dim in function':'local');$vars[]=$loc+$d+['owner'=>$fn,'storage'=>$scope];if($scope==='global')$globals[strtolower($d['name'])]=$d['type'].($d['bounds']?'[]':'');else $symbols[$fn][strtolower($d['name'])]=$d['type'].($d['bounds']?'[]':'');}
            if(preg_match('~^(?:for|while|do|repeat)\b~i',$s)){if(++$loop>1)hint($hints,'nested',$loc+['text'=>$s]);}
            if($loop>0){foreach(['math'=>'\b(?:sqrt|sin|cos|tan|pow|atan2?)\s*\(','array'=>'\.(?:insert|remove|sort|length)\b','io'=>'\b(?:OpenToWrite|OpenToRead|WriteLine|WriteString|ReadLine|CloseFile)\s*\(','sprite'=>'\b(?:SetSprite(?:Color|Scale|Size|Angle|Image)|CreateSprite|DeleteSprite)\s*\(','timer'=>'\b(?:GetMilliseconds|Timer|GetFrameTime)\s*\('] as $rule=>$pattern)if(preg_match('~'.$pattern.'~i',$s))hint($hints,$rule,$loc+['text'=>$s]);}
            if(preg_match('~^(?:next|endwhile|loop|until)\b~i',$s))$loop=max(0,$loop-1);
        }
    }
    $memo=[];$typeRows=[];$arrays=[];$nested=0;$maxDepth=0;$hist=[];$globalBytes=0;$globalUnknown=0;
    foreach($types as $key=>$t){$p=payload($key,$types,$constants,$memo);$typeRows[]=['name'=>$t['name'],'file'=>$t['file'],'line'=>$t['line']]+$p;$maxDepth=max($maxDepth,$p['depth']);if($p['depth']>1)$nested++;foreach($t['members'] as $m)if($m['bounds'])$arrays[]=$m+['owner'=>$t['name'],'storage'=>'member'];}
    foreach($vars as $v){if($v['bounds'])$arrays[]=$v;if($v['storage']!=='global')continue;$p=payload($v['type'],$types,$constants,$memo);$n=elementCount($v['bounds'],$constants);$b=$p['bytes']*($n??0);$valid=is_int($b)&&is_int($globalBytes+$b);if($valid)$globalBytes+=$b;if(!$valid||$n===null||($n>0&&!$p['complete']))$globalUnknown++;}
    foreach($arrays as &$a){$p=payload($a['type'],$types,$constants,$memo);$a['dimensions']=count($a['bounds']);$a['elements']=elementCount($a['bounds'],$constants);$a['elementBytes']=$p['bytes'];$a['complete']=$p['complete'];$b=$a['elements']===null?null:$a['elements']*$p['bytes'];$a['bytes']=is_int($b)?$b:null;$hist[$a['dimensions']]=($hist[$a['dimensions']]??0)+1;}unset($a);ksort($hist);
    // Infer only directly typed variables/member paths and direct calls with known returns.
    $infer=static function($expr,$fn)use(&$functions,$symbols,$globals,$types){$expr=trim(strtolower($expr));if(preg_match('~^([a-z_]\w*)\s*\(.*\)$~',$expr,$m))return $functions[$m[1]]['returns']??[];if(!preg_match('~^[a-z_]\w*[$#]?(?:\.[a-z_]\w*[$#]?)*$~',$expr))return [];$parts=explode('.',$expr);$n=array_shift($parts);$type=$symbols[$fn][$n]??$globals[$n]??'';foreach($parts as $member){$found='';foreach($types[$type]['members']??[] as $m)if(strtolower($m['name'])===$member){$found=$m['type'].($m['bounds']?'[]':'');break;}$type=$found;}return $type===''?[]:[$type];};
    for($pass=0;$pass<count($functions);$pass++){$changed=false;foreach($returns as $fn=>$items)foreach($items as $r)foreach($infer($r['text'],$fn) as $type)if(!in_array($type,$functions[$fn]['returns'],true)){$functions[$fn]['returns'][]=$type;$changed=true;}if(!$changed)break;}
    $udtReturns=[];$noCalls=0;foreach($functions as $fn=>&$f){$f['callSites']=$calls[$fn]??0;if(!$f['callSites'])$noCalls++;foreach($returns[$fn]??[] as $r)if(!$infer($r['text'],$fn))$f['unresolvedReturns']++;foreach($f['returns'] as $type)if(isset($types[$type])||substr($type,-2)==='[]'){$udtReturns[]=$f+['type'=>$type];hint($hints,'return',['file'=>$f['file'],'line'=>$f['line'],'text'=>$f['name'].' -> '.$type]);}}unset($f);
    foreach($rows as &$r){$p=payload(strtolower($r['type']),$types,$constants,$memo);$r['knownBytes']=$r['array']?null:$p['bytes'];$r['complete']=$r['array']?false:$p['complete'];$r['callSites']=$calls[strtolower($r['function'])]??0;}unset($r);
    usort($typeRows,static function($a,$b){return $b['bytes']<=>$a['bytes'];});usort($arrays,static function($a,$b){return ($b['bytes']??-1)<=>($a['bytes']??-1);});
    $multi=array_values(array_filter($arrays,static function($a){return $a['dimensions']>1;}));
    $typeDepths=[];$deepest=[];foreach($typeRows as $t){$typeDepths[$t['name']]=$t['depth'];if($t['depth']===$maxDepth)$deepest[]=$t['name'];}arsort($typeDepths,SORT_NUMERIC);
    foreach($typeRows as $t)if($t['depth']>=4)hint($hints,'deep',['file'=>$t['file'],'line'=>$t['line'],'text'=>$t['name'].' | depth '.$t['depth'].' | '.$t['bytes'].' known numeric bytes']);
    return ['files'=>count($files),'functions'=>$functionCount,'types'=>count($types),'referenceParameters'=>$ref,'valueParameters'=>$value,'arrayParameters'=>$arrayParams,'issues'=>$issues,'rows'=>$rows,'maxTypeDepth'=>$maxDepth,'nestedTypes'=>$nested,'multidimensionalArrays'=>count($multi),'arrayDimensionCounts'=>$hist,'multidimensionalArrayRows'=>$multi,'typeDepths'=>$typeDepths,'deepestTypes'=>$deepest,'typeRows'=>$typeRows,'arrays'=>$arrays,'globalNumericBytes'=>$globalBytes,'globalIncompleteDeclarations'=>$globalUnknown,'declarationHints'=>$declarationHints,'functionRows'=>array_values($functions),'udtReturns'=>$udtReturns,'noDirectCalls'=>$noCalls,'includeEdges'=>$edges,'hints'=>$hints];
}
function h($v): string {return htmlspecialchars((string)$v,ENT_QUOTES|ENT_SUBSTITUTE,'UTF-8');}
function table(array $rows,array $columns): void {
    if(!$rows){echo '<p class="muted">None found.</p>';return;}
    echo '<div class="scroll"><table><thead><tr>';foreach($columns as $label=>$key)echo '<th>'.h($label).'</th>';echo '</tr></thead><tbody>';
    foreach($rows as $r){echo '<tr>';foreach($columns as $key){$v=$r[$key]??null;if(is_array($v))$v=implode(', ',array_map(static function($x){return $x===''?'empty':$x;},$v));elseif(is_bool($v))$v=$v?'yes':'no';echo '<td>'.h($v??'unknown').'</td>';}echo '</tr>';}echo '</tbody></table></div>';
}
function projectName(string $root,array $files): array {
    $agk=glob($root.'/*.agk')?:[];$names=[];foreach($agk as $f)if(($r=realpath($f))!==false&&inside($r,$root))$names[]=basename($f);
    $title='';if(preg_match('~^\s*SetWindowTitle\s*\(\s*"([^"\r\n]+)"\s*\)~mi',$files['main.agc']??'',$m))$title=$m[1];
    return ['windowTitle'=>$title,'projectFiles'=>$names];
}
$cli=PHP_SAPI==='cli';
if(!$cli&&!in_array($_SERVER['REMOTE_ADDR']??'',['127.0.0.1','::1','::ffff:127.0.0.1'],true)){http_response_code(403);exit('Local access only.');}
$base=__DIR__;if(basename(__DIR__)==='tools'&&is_dir(dirname(__DIR__).'/source'))$base=dirname(__DIR__);
$requested=DEFAULT_SOURCE;if($cli){foreach($argv as $arg)if(strpos($arg,'--source=')===0)$requested=substr($arg,9);}elseif(isset($_GET['source'])&&is_string($_GET['source']))$requested=$_GET['source'];
$json=$cli?in_array('--json',$argv,true):($_GET['format']??'')==='json';$report=null;$error='';
try{[$root,$folder]=resolveSource($base,$requested);$files=[];$edges=[];$issues=[];visit($root.'/main.agc',$root,$files,$edges,$issues);$report=scan($files,$edges,$issues)+['sourceFolder'=>$folder,'project'=>projectName($root,$files)];}catch(Throwable $e){$error=$e->getMessage();}
if($cli||$json){if(!$report){if($cli)fwrite(STDERR,$error.PHP_EOL);else{http_response_code(400);header('Content-Type: application/json; charset=UTF-8');echo json_encode(['error'=>$error]);}exit(2);}if($json){if(!$cli)header('Content-Type: application/json; charset=UTF-8');echo json_encode($report,JSON_PRETTY_PRINT|JSON_UNESCAPED_SLASHES|JSON_INVALID_UTF8_SUBSTITUTE).PHP_EOL;}else{echo 'AGK Static Code Analyzer | /'.$report['sourceFolder'].PHP_EOL;foreach(['files','functions','types','referenceParameters','valueParameters','arrayParameters','maxTypeDepth','nestedTypes','multidimensionalArrays','globalNumericBytes'] as $k)echo $k.': '.$report[$k].PHP_EOL;foreach($report['rows'] as $r)if(!$r['ref'])echo $r['file'].':'.$r['line'].' '.$r['function'].'.'.$r['parameter'].' ('.$r['type'].')'.PHP_EOL;echo 'Parser hints: '.count($report['issues']).' | Use --json for details.'.PHP_EOL;}exit($report['issues']?2:0);}
header('Content-Type: text/html; charset=UTF-8');
?>
<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title><?=h($report['sourceFolder']??'AGK')?> | Static Code Analyzer</title><style>
*{box-sizing:border-box}body{font:15px/1.6 system-ui,sans-serif;background:#101820;color:#e5edf5;margin:auto;padding:28px;max-width:1280px}h1{color:#8fddc5;margin:0 0 8px;overflow-wrap:anywhere}h2{font-size:21px;margin:0 0 14px}h3{margin:24px 0 12px}p{margin:12px 0 18px}.muted{color:#acbdca}a,summary{color:#8fddc5}section,details{margin:26px 0;padding:20px;background:#15212c;border:1px solid #344656;border-radius:10px}summary{cursor:pointer;font-weight:600}summary+*{margin-top:18px}.stats{display:grid;grid-template-columns:repeat(auto-fit,minmax(145px,1fr));gap:12px;margin:16px 0 24px}.stat{background:#1b2935;padding:16px;border-radius:8px;overflow-wrap:anywhere}.stat b{display:block;font-size:25px;margin-top:8px}label{display:block;margin:14px 0 9px}input,button,select{font:inherit;padding:10px 12px;border:1px solid #536576;border-radius:6px;background:#1b2935;color:white}input{width:min(100%,500px)}button{cursor:pointer;margin:8px 0}table{border-collapse:collapse;width:100%;margin:16px 0 8px}th,td{text-align:left;padding:10px 12px;border-bottom:1px solid #344656;overflow-wrap:anywhere}th{color:#8fddc5}.scroll{overflow:auto}.warn{color:#ffc480}code{color:#a8e4ed}nav{display:flex;gap:18px;flex-wrap:wrap;margin:20px 0}output{display:block;font-size:24px;margin-top:14px}li{margin:9px 0} [hidden]{display:none!important}
</style></head><body>
<h1><?=h('/'.($report['sourceFolder']??trim($requested,'/')))?></h1><p class="muted">AGK Static Code Analyzer | Local, read-only source analysis</p>
<form method="get"><label for="source">Source folder (relative to project directory)</label><input id="source" name="source" value="<?=h($report['sourceFolder']??$requested)?>" required> <button type="submit">Scan project</button></form>
<?php if(!$report): ?><section><h2 class="warn">Source unavailable</h2><p><?=h($error)?></p><p>Place this PHP file next to <code>source/main.agc</code> or select a project subfolder.</p></section><?php else: ?>
<p>Window title: <strong><?=h($report['project']['windowTitle']?:'not detected')?></strong> &nbsp; | &nbsp; AGK project: <?=h(implode(', ',$report['project']['projectFiles'])?:'not detected')?></p>
<nav><a href="?<?=h(http_build_query(['source'=>$report['sourceFolder'],'format'=>'json']))?>">JSON report</a><a href="#copies">Value parameters</a><a href="#memory">Memory</a><a href="#recommendations">Recommendations</a><a href="#functions">Functions</a></nav>
<div class="stats"><?php foreach(['files'=>'Files','functions'=>'Functions','types'=>'Types','referenceParameters'=>'REF parameters','valueParameters'=>'Value parameters','arrayParameters'=>'Array parameters','issues'=>'Parser hints'] as $k=>$label): ?><div class="stat"><?=h($label)?><b><?=h(is_array($report[$k])?count($report[$k]):$report[$k])?></b></div><?php endforeach;?></div>
<div class="stats"><?php $dim=$report['arrayDimensionCounts'];foreach(['Max. type depth'=>$report['maxTypeDepth'],'Nested types'=>$report['nestedTypes'],'All arrays'=>count($report['arrays']),'Multidimensional arrays'=>$report['multidimensionalArrays'],'2D'=>$dim[2]??0,'3D'=>$dim[3]??0,'4D+'=>array_sum(array_filter($dim,static function($k){return $k>=4;},ARRAY_FILTER_USE_KEY))] as $label=>$v):?><div class="stat"><?=h($label)?><b><?=h($v)?></b></div><?php endforeach;?></div>
<p class="muted">Type depth starts at 1. Array counts refer to declaration sites (including DIM), not accesses or runtime instances. Parser hints are not compiler errors.</p>
<?php if($report['issues']):?><section><h2 class="warn">Parser hints</h2><?php table($report['issues'],['File'=>'file','Line'=>'line','Reason'=>'reason','Source'=>'text']);?></section><?php endif;?>
<section id="copies"><h2>Value parameters</h2><p>Review possible copies and side effects before changing to REF. A local copy can be intentional.</p><label for="filter">Filter by file, function, parameter or type</label><input id="filter" type="search" placeholder="e.g. TPosition"><div id="copytable"><?php table(array_values(array_filter($report['rows'],static function($r){return !$r['ref'];})),['File'=>'file','Line'=>'line','Function'=>'function','Parameter'=>'parameter','Type'=>'type','Array'=>'array','Known bytes'=>'knownBytes','Payload complete'=>'complete','Call sites'=>'callSites']);?></div></section>
<section id="memory"><h2>Nominal numeric payload (not process RAM)</h2><div class="stats"><div class="stat">Known initial global payload<b><?=h(number_format($report['globalNumericBytes']/1024,2))?> KiB</b></div><div class="stat">Incomplete global declarations<b><?=h($report['globalIncompleteDeclarations'])?></b></div></div><p>Assumes 4 bytes per integer/float and inclusive array bounds. Only recognized top-level or explicitly global declarations are counted; this is a source inventory, not an allocation trace. No strings, padding, array metadata, allocation overhead, engine, media, GPU or browser memory. Arrays can resize; local variables are not summed as simultaneous RAM. Dynamic bounds and unsupported constant expressions are unknown.</p><label for="typecalc">Type for a runtime element-count scenario</label><select id="typecalc"><?php foreach($report['typeRows'] as $t):?><option value="<?=h($t['bytes'])?>"><?=h($t['name'].' | '.$t['bytes'].' known bytes'.($t['complete']?'':' + unknown'))?></option><?php endforeach;?></select><label for="elements">Number of elements</label><input type="number" id="elements" min="0" max="1000000000" value="1000"><output id="estimate"></output><p class="muted">Illustrative known payload only, not a measured RAM figure.</p></section>
<details><summary>Type inventory (<?=h($report['types'])?>)</summary><p>Deepest types: <?=h(implode(', ',$report['deepestTypes'])?:'none')?></p><?php table($report['typeRows'],['Type'=>'name','File'=>'file','Line'=>'line','Depth'=>'depth','Known bytes'=>'bytes','Known payload complete'=>'complete']);?></details>
<?php if($report['declarationHints']):?><details><summary>Memory declaration hints (<?=h(count($report['declarationHints']))?>)</summary><p>These declarations are not included in the numeric estimate.</p><?php table($report['declarationHints'],['File'=>'file','Line'=>'line','Reason'=>'reason','Source'=>'text']);?></details><?php endif;?>
<details><summary>Array inventory (<?=h(count($report['arrays']))?>)</summary><?php table($report['arrays'],['File'=>'file','Line'=>'line','Owner'=>'owner','Scope'=>'storage','Name'=>'name','Type'=>'type','Bounds'=>'bounds','Dimensions'=>'dimensions','Initial elements'=>'elements','Known element bytes'=>'elementBytes','Known initial bytes'=>'bytes','Complete element'=>'complete']);?></details>
<section id="recommendations"><h2>HTML5 performance review</h2><p>Static review candidates, inspired by measured AGK workloads. Loop syntax does not prove a hot path; profile before changing behavior. No speedup is promised.</p>
<?php $advice=['value'=>['Value copies','Use REF only when caller state and aliasing remain correct.'],'return'=>['Type / array returns','Consider an output REF if the caller overwrites the same object.'],'deep'=>['Deep types (depth 4+)','Inspect hot copies and consider compact records when measurements justify it. Nesting itself is not a defect.'],'nested'=>['Nested loops','Measure candidate counts; reject impossible collisions before detailed geometry.'],'math'=>['Math inside loops','Check invariants, cached values or equivalent squared-distance tests.'],'array'=>['Array work inside loops','Review slot scans, resizing, stable removal order and index references.'],'io'=>['File operations inside loops','Avoid per-frame logging; buffer or gate diagnostic I/O in HTML5.'],'sprite'=>['Sprite changes inside loops','Measure reuse, shared sprites, LUTs and visibility culling.'],'timer'=>['Time calls inside loops','Check whether a shared timestamp or elapsed-time scheduling is appropriate.']];foreach($advice as $k=>$a):$hits=$report['hints'][$k]??[];?><details><summary><?=h($a[0])?> (<?=h(count($hits))?>)</summary><p><?=h($a[1])?></p><?php table($hits,['File'=>'file','Line'=>'line','Candidate'=>'text']);?></details><?php endforeach;?></section>
<details id="functions"><summary>Function inventory (<?=h($report['functions'])?>) | <?=h($report['noDirectCalls'])?> without a direct call found</summary><p>Lexical call occurrences, not runtime frequency. Indirect calls may be missed; inferred return types cover directly typed variables, simple members and known direct calls only. Do not delete functions solely from this count.</p><h3>Inferred UDT / array return functions</h3><?php table($report['udtReturns'],['Function'=>'name','File'=>'file','Line'=>'line','Type'=>'type','Call sites'=>'callSites']);?><h3>All functions</h3><?php table($report['functionRows'],['Function'=>'name','File'=>'file','Line'=>'line','Span (lines)'=>'lines','Call sites'=>'callSites','Inferred returns'=>'returns','Unresolved return expressions'=>'unresolvedReturns']);?></details>
<details><summary>Include graph (<?=h(count($report['includeEdges']))?> edges)</summary><?php table($report['includeEdges'],['From'=>'file','Line'=>'line','To'=>'target']);?></details>
<script>const f=document.getElementById('filter');f.addEventListener('input',()=>{for(const r of document.querySelectorAll('#copytable tbody tr'))r.hidden=!r.textContent.toLowerCase().includes(f.value.toLowerCase());});const t=document.getElementById('typecalc'),n=document.getElementById('elements'),o=document.getElementById('estimate');function calc(){const b=Number(t.value)*Math.max(0,Number(n.value)||0);o.textContent=(b/1024).toLocaleString(undefined,{maximumFractionDigits:2})+' KiB | '+b.toLocaleString()+' bytes';}t.addEventListener('change',calc);n.addEventListener('input',calc);calc();</script>
<?php endif;?><footer class="muted">Static analysis is not an AGK compiler or a runtime profiler.</footer></body></html>
