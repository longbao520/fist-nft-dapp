<?php
$id = intval($_GET['id'] ?? 0);
$manifest = json_decode(file_get_contents(__DIR__ . '/manifest.json'), true);
if ($id < 1 || $id > 1000) { http_response_code(404); exit; }
$m = $manifest[$id - 1];
$files = ['青龙'=>'qinglong','五爪金龙'=>'jinlong','麒麟'=>'qilin','朱雀'=>'zhuque','白虎'=>'baihu','玄武'=>'xuanwu','貔貅'=>'pixiu','凤凰'=>'fenghuang'];
$img = imagecreatefromjpeg(__DIR__ . '/bases/' . $files[$m['beast']] . '.jpg');
$colors = ['普通'=>[140,140,140],'稀有'=>[46,134,193],'史诗'=>[142,68,173],'传说'=>[212,160,32],'神话'=>[192,40,40]];
$widths = ['普通'=>6,'稀有'=>10,'史诗'=>14,'传说'=>18,'神话'=>24];
$stars = ['普通'=>1,'稀有'=>2,'史诗'=>3,'传说'=>4,'神话'=>5];
[$r,$g,$b] = $colors[$m['tier']];
$color = imagecolorallocate($img, $r, $g, $b);
$w = $widths[$m['tier']];
imagesetthickness($img, $w);
imagerectangle($img, $w/2, $w/2, 800-$w/2, 800-$w/2, $color);
imagesetthickness($img, 2);
imagerectangle($img, $w+8, $w+8, 800-$w-8, 800-$w-8, $color);
// seal
$red = imagecolorallocate($img, 178, 34, 34);
imagefilledrectangle($img, 682, 682, 766, 766, $red);
$white = imagecolorallocate($img, 255, 255, 255);
// stars as dots (GD built-in font has no CJK/star glyphs reliably)
for ($i = 0; $i < $stars[$m['tier']]; $i++) {
  imagefilledellipse($img, 44 + $i*30, 44, 18, 18, $color);
}
header('Content-Type: image/jpeg');
header('Cache-Control: public, max-age=86400');
imagejpeg($img, null, 86);
imagedestroy($img);
