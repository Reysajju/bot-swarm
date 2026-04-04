const fs = require('fs');
const path = require('path');

const filesToUpdate = ['about.html', 'contact.html', 'faq.html', 'dashboard.html', 'onboarding.html', 'sitemap.html'];
const webappDir = path.join(__dirname, '..', 'webapp');

const speedTags = `
    <!-- Speed Optimization: Resource Hints -->
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@300;400;500;600&family=Playfair+Display:ital,wght@0,400;0,600;0,700;1,400&display=swap" rel="stylesheet">
`;

filesToUpdate.forEach(file => {
    const filePath = path.join(webappDir, file);
    if (!fs.existsSync(filePath)) return;

    let content = fs.readFileSync(filePath, 'utf8');

    // Remove old @import and <link rel="stylesheet" href="css/styles.css"> if it exists without preconnects
    // To be safe, we just inject the preconnects right before the styles.css link.
    if (!content.includes('fonts.googleapis.com')) {
        content = content.replace('<link rel="stylesheet" href="css/styles.css">', speedTags + '\n    <link rel="stylesheet" href="css/styles.css">');
        fs.writeFileSync(filePath, content);
        console.log(`Updated ${file}`);
    }
});
