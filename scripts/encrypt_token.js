/**
 * Bot Swarm — Token Encryption Utility
 * AES-256-GCM encryption for OAuth tokens and SMTP passwords
 * 
 * Usage:
 *   const { encryptToken, decryptToken } = require('./encrypt_token');
 *   const encrypted = encryptToken('my-secret-token', process.env.TOKEN_ENCRYPTION_KEY);
 *   const decrypted = decryptToken(encrypted, process.env.TOKEN_ENCRYPTION_KEY);
 * 
 * Storage format: "iv_hex:auth_tag_hex:ciphertext_hex"
 */

const crypto = require('crypto');

const ALGORITHM = 'aes-256-gcm';
const IV_LENGTH = 16;      // 128 bits
const TAG_LENGTH = 16;     // 128 bits
const KEY_LENGTH = 32;     // 256 bits

/**
 * Encrypt a plaintext string using AES-256-GCM
 * @param {string} plaintext - The token or secret to encrypt
 * @param {string} hexKey - 64-character hex string (32 bytes)
 * @returns {string} Encrypted bundle: "iv:authTag:ciphertext" (all hex)
 */
function encryptToken(plaintext, hexKey) {
    if (!plaintext || !hexKey) {
        throw new Error('Both plaintext and hexKey are required');
    }

    const key = Buffer.from(hexKey, 'hex');
    if (key.length !== KEY_LENGTH) {
        throw new Error(`Encryption key must be ${KEY_LENGTH} bytes (${KEY_LENGTH * 2} hex chars), got ${key.length} bytes`);
    }

    // Generate random IV for each encryption (critical for GCM security)
    const iv = crypto.randomBytes(IV_LENGTH);

    const cipher = crypto.createCipheriv(ALGORITHM, key, iv, { authTagLength: TAG_LENGTH });

    let encrypted = cipher.update(plaintext, 'utf8', 'hex');
    encrypted += cipher.final('hex');
    const authTag = cipher.getAuthTag().toString('hex');

    // Bundle: iv:authTag:ciphertext
    return `${iv.toString('hex')}:${authTag}:${encrypted}`;
}

/**
 * Decrypt an encrypted bundle using AES-256-GCM
 * @param {string} encryptedBundle - "iv:authTag:ciphertext" (all hex)
 * @param {string} hexKey - 64-character hex string (32 bytes)
 * @returns {string} Decrypted plaintext
 */
function decryptToken(encryptedBundle, hexKey) {
    if (!encryptedBundle || !hexKey) {
        throw new Error('Both encryptedBundle and hexKey are required');
    }

    const parts = encryptedBundle.split(':');
    if (parts.length !== 3) {
        throw new Error('Invalid encrypted bundle format. Expected "iv:authTag:ciphertext"');
    }

    const [ivHex, authTagHex, ciphertext] = parts;
    const key = Buffer.from(hexKey, 'hex');
    const iv = Buffer.from(ivHex, 'hex');
    const authTag = Buffer.from(authTagHex, 'hex');

    if (key.length !== KEY_LENGTH) {
        throw new Error(`Encryption key must be ${KEY_LENGTH} bytes`);
    }

    const decipher = crypto.createDecipheriv(ALGORITHM, key, iv, { authTagLength: TAG_LENGTH });
    decipher.setAuthTag(authTag);

    let decrypted = decipher.update(ciphertext, 'hex', 'utf8');
    decrypted += decipher.final('utf8');
    return decrypted;
}

/**
 * Generate a new encryption key (run once during setup)
 * @returns {string} 64-character hex string
 */
function generateEncryptionKey() {
    return crypto.randomBytes(KEY_LENGTH).toString('hex');
}

/**
 * Generate HMAC signature for webhook payloads
 * @param {string} payload - JSON string payload
 * @param {string} secret - HMAC secret key
 * @param {string} timestamp - Unix timestamp string
 * @returns {string} HMAC-SHA256 hex signature
 */
function signWebhookPayload(payload, secret, timestamp) {
    const message = `${timestamp}.${payload}`;
    return crypto.createHmac('sha256', secret).update(message).digest('hex');
}

/**
 * Verify HMAC signature (timing-safe)
 * @param {string} payload - JSON string payload
 * @param {string} secret - HMAC secret key
 * @param {string} timestamp - Unix timestamp string
 * @param {string} signature - Received signature to verify
 * @returns {boolean} True if valid
 */
function verifyWebhookSignature(payload, secret, timestamp, signature) {
    const expected = signWebhookPayload(payload, secret, timestamp);
    
    try {
        return crypto.timingSafeEqual(
            Buffer.from(signature, 'hex'),
            Buffer.from(expected, 'hex')
        );
    } catch {
        return false;
    }
}

// ── CLI mode: generate keys when run directly ──
if (require.main === module) {
    console.log('═══════════════════════════════════════════');
    console.log('  Bot Swarm — Security Key Generator');
    console.log('═══════════════════════════════════════════');
    console.log('');
    console.log(`TOKEN_ENCRYPTION_KEY=${generateEncryptionKey()}`);
    console.log(`WEBHOOK_HMAC_SECRET=${crypto.randomBytes(32).toString('hex')}`);
    console.log(`N8N_ENCRYPTION_KEY=${crypto.randomBytes(32).toString('hex')}`);
    console.log('');
    console.log('Add these to your .env file.');
    console.log('NEVER commit these keys to version control!');
    console.log('═══════════════════════════════════════════');
}

module.exports = {
    encryptToken,
    decryptToken,
    generateEncryptionKey,
    signWebhookPayload,
    verifyWebhookSignature
};
