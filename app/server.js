const express = require('express');
const app = express();
const PORT = process.env.PORT || 3000;

// 健康检查端点
app.get('/health', (req, res) => {
  res.json({ 
    status: 'healthy', 
    timestamp: new Date().toISOString(),
    version: process.env.APP_VERSION || '1.0.0'
  });
});

// 主页
app.get('/', (req, res) => {
  res.send(`
    <!DOCTYPE html>
    <html>
    <head>
      <title>CI/CD 供应链安全演示</title>
      <style>
        body {
          font-family: Arial, sans-serif;
          max-width: 800px;
          margin: 50px auto;
          padding: 20px;
          background: #f5f5f5;
        }
        .container {
          background: white;
          padding: 30px;
          border-radius: 8px;
          box-shadow: 0 2px 4px rgba(0,0,0,0.1);
        }
        h1 { color: #2c3e50; }
        .badge {
          display: inline-block;
          padding: 5px 10px;
          margin: 5px;
          border-radius: 3px;
          font-size: 12px;
          font-weight: bold;
        }
        .success { background: #27ae60; color: white; }
        .info { background: #3498db; color: white; }
        code {
          background: #ecf0f1;
          padding: 2px 6px;
          border-radius: 3px;
          font-family: monospace;
        }
      </style>
    </head>
    <body>
      <div class="container">
        <h1>🚀 CI/CD 供应链安全演示</h1>
        <p>这是一个演示应用，展示完整的 CI/CD 流水线和供应链安全实践。</p>
        
        <h2>✅ 已实现的功能</h2>
        <div>
          <span class="badge success">容器化部署</span>
          <span class="badge success">SBOM 生成</span>
          <span class="badge success">漏洞扫描</span>
          <span class="badge success">镜像签名</span>
          <span class="badge success">自动化测试</span>
        </div>
        
        <h2>📋 API 端点</h2>
        <ul>
          <li><code>GET /</code> - 主页</li>
          <li><code>GET /health</code> - 健康检查</li>
          <li><code>GET /api/info</code> - 应用信息</li>
        </ul>
        
        <h2>🔒 供应链安全</h2>
        <p>本应用的构建过程包含：</p>
        <ul>
          <li><strong>SBOM 生成</strong>：使用 Syft 生成软件物料清单</li>
          <li><strong>漏洞扫描</strong>：使用 Grype 扫描已知漏洞</li>
          <li><strong>镜像签名</strong>：使用 Cosign 签名验证</li>
          <li><strong>依赖锁定</strong>：固定所有依赖版本</li>
        </ul>
        
        <p style="margin-top: 30px; color: #7f8c8d; font-size: 14px;">
          版本: ${process.env.APP_VERSION || '1.0.0'} | 
          构建时间: ${process.env.BUILD_TIME || 'N/A'}
        </p>
      </div>
    </body>
    </html>
  `);
});

// 应用信息端点
app.get('/api/info', (req, res) => {
  res.json({
    name: 'demo-app',
    version: process.env.APP_VERSION || '1.0.0',
    buildTime: process.env.BUILD_TIME || 'N/A',
    nodeVersion: process.version,
    platform: process.platform,
    uptime: process.uptime()
  });
});

// 启动服务器
app.listen(PORT, () => {
  console.log(`✅ 服务器运行在端口 ${PORT}`);
  console.log(`🌐 访问 http://localhost:${PORT}`);
});

// 导出用于测试
module.exports = app;
