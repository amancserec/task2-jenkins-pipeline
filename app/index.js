const express = require('express');
const app = express();
const PORT = process.env.PORT || 3000;

// Health check endpoint (required for Docker HEALTHCHECK and smoke tests)
app.get('/health', (req, res) => {
    res.status(200).json({
        status: 'healthy',
        uptime: process.uptime(),
        timestamp: new Date().toISOString(),
        build: process.env.BUILD_NUMBER || 'local'
    });
});

// Root endpoint
app.get('/', (req, res) => {
    res.json({
        message: 'Node.js Demo App — CI/CD Pipeline',
        version: '1.0.0',
        pipeline: 'Jenkins → DockerHub → Deploy'
    });
});

// API endpoint
app.get('/api/info', (req, res) => {
    res.json({
        app: 'nodejs-demo-app',
        environment: process.env.NODE_ENV || 'development',
        node_version: process.version
    });
});

app.listen(PORT, '0.0.0.0', () => {
    console.log(`✅ Server running on port ${PORT}`);
    console.log(`   Health check: http://localhost:${PORT}/health`);
});

module.exports = app;
