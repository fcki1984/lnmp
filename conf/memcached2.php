<?php
$mem = new Memcached();
$mem->addServer('127.0.0.1', 11211);
$mem->set('lnmp_test', 'Hello Memcached!', 60);
echo 'Memcached test: ' . htmlspecialchars((string)$mem->get('lnmp_test'), ENT_QUOTES, 'UTF-8');
