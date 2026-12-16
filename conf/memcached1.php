<?php
$mem = new Memcache();
$mem->connect('127.0.0.1', 11211);
$mem->set('lnmp_test', 'Hello Memcache!', 0, 60);
echo 'Memcache test: ' . htmlspecialchars((string)$mem->get('lnmp_test'), ENT_QUOTES, 'UTF-8');
