// 简单的测试脚本
const http = require('http');

console.log('🧪 运行测试...\n');

// 测试计数器
let passed = 0;
let failed = 0;

// 测试辅助函数
function assert(condition, message) {
  if (condition) {
    console.log(`✅ PASS: ${message}`);
    passed++;
  } else {
    console.log(`❌ FAIL: ${message}`);
    failed++;
  }
}

// 测试 1: 基本功能测试
function testBasicFunctionality() {
  console.log('测试 1: 基本功能');
  const express = require('express');
  assert(typeof express === 'function', 'Express 模块加载成功');
  
  const app = require('./server.js');
  assert(typeof app === 'function', '应用导出正确');
}

// 测试 2: 环境变量测试
function testEnvironmentVariables() {
  console.log('\n测试 2: 环境变量');
  const version = process.env.APP_VERSION || '1.0.0';
  assert(version.length > 0, '版本号存在');
  assert(/^\d+\.\d+\.\d+/.test(version), '版本号格式正确');
}

// 测试 3: Node.js 版本检查
function testNodeVersion() {
  console.log('\n测试 3: Node.js 版本');
  const nodeVersion = process.version;
  const majorVersion = parseInt(nodeVersion.slice(1).split('.')[0]);
  assert(majorVersion >= 16, `Node.js 版本 >= 16 (当前: ${nodeVersion})`);
}

// 测试 4: 依赖检查
function testDependencies() {
  console.log('\n测试 4: 依赖检查');
  const packageJson = require('./package.json');
  assert(packageJson.dependencies.express !== undefined, 'Express 依赖存在');
  assert(packageJson.name === 'demo-app', '包名正确');
  assert(packageJson.version === '1.0.0', '包版本正确');
}

// 运行所有测试
try {
  testBasicFunctionality();
  testEnvironmentVariables();
  testNodeVersion();
  testDependencies();
  
  console.log('\n' + '='.repeat(50));
  console.log(`📊 测试结果: ${passed} 通过, ${failed} 失败`);
  console.log('='.repeat(50));
  
  if (failed > 0) {
    process.exit(1);
  } else {
    console.log('\n🎉 所有测试通过！');
    process.exit(0);
  }
} catch (error) {
  console.error('\n❌ 测试执行出错:', error.message);
  process.exit(1);
}
