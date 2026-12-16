<?php
$redis = new Redis();
$redis->connect('127.0.0.1', 6379);
$redis->set('lnmp_test', 'Hello Redis!');
echo 'Redis test: ' . htmlspecialchars((string)$redis->get('lnmp_test'), ENT_QUOTES, 'UTF-8');
