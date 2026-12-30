<?php
$id = intval($_GET['id'] ?? 0);
$manifest = json_decode(file_get_contents(__DIR__ . '/manifest.json'), true);
if ($id < 1 || $id > 1000) { http_response_code(404); echo json_encode(['error'=>'not found']); exit; }
$m = $manifest[$id - 1];
header('Content-Type: application/json; charset=utf-8');
echo json_encode([
  'name' => sprintf('FNFT #%04d · %s', $id, $m['beast']),
  'description' => '国潮神兽 FNFT，' . $m['tier'] . '级' . $m['beast'] . '。BSC 测试网练手版，无真实价值。',
  'image' => 'https://web3.yzz.me/dapp/nft/images/' . $id . '.jpg',
  'attributes' => [
    ['trait_type'=>'神兽','value'=>$m['beast']],
    ['trait_type'=>'稀有度','value'=>$m['tier']],
    ['trait_type'=>'特效','value'=>$m['effect']],
    ['trait_type'=>'配饰','value'=>$m['accessory']],
    ['trait_type'=>'边框','value'=>$m['frame']],
  ]
], JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
