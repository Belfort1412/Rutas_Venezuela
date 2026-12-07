<?php
require_once(__DIR__ . "/comun.php");
$_SESSION = [];
session_destroy();
header("Location: Login.php");
