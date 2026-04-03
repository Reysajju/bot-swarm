/**
 * Bot Swarm — Frontend Application Logic
 * Handles onboarding form, dashboard interactions, and API calls
 */

// ═══════════════════════════════════════════════════════════
// CONFIGURATION
// ═══════════════════════════════════════════════════════════

const CONFIG = {
    // Replace with your actual backend URLs
    SUPABASE_URL: 'https://your-project.supabase.co',
    SUPABASE_ANON_KEY: 'eyJ...your_anon_key',
    N8N_WEBHOOK_URL: 'https://n8n.yourdomain.com',
    GOOGLE_CLIENT_ID: 'your-client-id.apps.googleusercontent.com',
    GOOGLE_REDIRECT_URI: 'https://n8n.yourdomain.com/webhook/oauth/callback'
};

// ═══════════════════════════════════════════════════════════
// STEPPER — Multi-step form navigation
// ═══════════════════════════════════════════════════════════

let currentStep = 1;
const totalSteps = 5;

function nextStep(step) {
    // Validate current step before advancing
    if (!validateStep(currentStep)) return;

    document.getElementById(`step-${currentStep}`).style.display = 'none';
    document.getElementById(`step-${step}`).style.display = 'block';

    // Update stepper UI
    updateStepper(step);
    currentStep = step;

    // Scroll to top of form
    window.scrollTo({ top: 200, behavior: 'smooth' });
}

function prevStep(step) {
    document.getElementById(`step-${currentStep}`).style.display = 'none';
    document.getElementById(`step-${step}`).style.display = 'block';
    updateStepper(step);
    currentStep = step;
    window.scrollTo({ top: 200, behavior: 'smooth' });
}

function updateStepper(activeStep) {
    const steps = document.querySelectorAll('#stepper .step');
    const connectors = document.querySelectorAll('#stepper .step-connector');

    steps.forEach((el, idx) => {
        const stepNum = idx + 1;
        el.classList.remove('active', 'completed');
        if (stepNum === activeStep) {
            el.classList.add('active');
        } else if (stepNum < activeStep) {
            el.classList.add('completed');
        }
    });

    connectors.forEach((el, idx) => {
        el.classList.toggle('active', idx + 1 < activeStep);
    });
}

function validateStep(step) {
    let valid = true;
    const panel = document.getElementById(`step-${step}`);
    const requiredFields = panel.querySelectorAll('[required]');

    requiredFields.forEach(field => {
        if (!field.value.trim()) {
            field.style.borderColor = 'var(--error-500)';
            valid = false;

            // Remove error styling on input
            field.addEventListener('input', () => {
                field.style.borderColor = '';
            }, { once: true });
        }
    });

    if (!valid) {
        showToast('Please fill in all required fields.', 'error');
    }

    return valid;
}

// ═══════════════════════════════════════════════════════════
// OPERATING HOURS — Dynamic day/time picker
// ═══════════════════════════════════════════════════════════

const DAYS = [
    { key: 'mon', label: 'Monday' },
    { key: 'tue', label: 'Tuesday' },
    { key: 'wed', label: 'Wednesday' },
    { key: 'thu', label: 'Thursday' },
    { key: 'fri', label: 'Friday' },
    { key: 'sat', label: 'Saturday' },
    { key: 'sun', label: 'Sunday' }
];

const DEFAULT_HOURS = {
    mon: { start: '09:00', end: '17:00', enabled: true },
    tue: { start: '09:00', end: '17:00', enabled: true },
    wed: { start: '09:00', end: '17:00', enabled: true },
    thu: { start: '09:00', end: '17:00', enabled: true },
    fri: { start: '09:00', end: '17:00', enabled: true },
    sat: { start: '09:00', end: '14:00', enabled: false },
    sun: { start: '10:00', end: '14:00', enabled: false }
};

function initOperatingHours() {
    const container = document.getElementById('operating-hours');
    if (!container) return;

    container.innerHTML = DAYS.map(day => {
        const defaults = DEFAULT_HOURS[day.key];
        return `
            <div style="display:flex;align-items:center;gap:var(--space-md);padding:var(--space-sm) var(--space-md);background:rgba(255,255,255,0.02);border-radius:var(--radius-md);">
                <label style="display:flex;align-items:center;gap:var(--space-sm);width:140px;cursor:pointer;">
                    <input type="checkbox" id="day_${day.key}" ${defaults.enabled ? 'checked' : ''}
                           onchange="toggleDayHours('${day.key}', this.checked)"
                           style="accent-color:var(--primary-500);">
                    <span style="font-size:var(--font-size-sm);font-weight:500;color:var(--gray-200);">${day.label}</span>
                </label>
                <div id="hours_${day.key}" style="display:${defaults.enabled ? 'flex' : 'none'};align-items:center;gap:var(--space-sm);">
                    <input type="time" id="start_${day.key}" class="form-input" value="${defaults.start}" style="width:130px;padding:0.5rem;">
                    <span style="color:var(--gray-500);">to</span>
                    <input type="time" id="end_${day.key}" class="form-input" value="${defaults.end}" style="width:130px;padding:0.5rem;">
                </div>
                <div id="closed_${day.key}" style="display:${defaults.enabled ? 'none' : 'block'};color:var(--gray-500);font-size:var(--font-size-sm);">Closed</div>
            </div>
        `;
    }).join('');
}

function toggleDayHours(day, enabled) {
    document.getElementById(`hours_${day}`).style.display = enabled ? 'flex' : 'none';
    document.getElementById(`closed_${day}`).style.display = enabled ? 'none' : 'block';
}

function getOperatingHours() {
    const hours = {};
    DAYS.forEach(day => {
        const checkbox = document.getElementById(`day_${day.key}`);
        if (checkbox && checkbox.checked) {
            hours[day.key] = {
                start: document.getElementById(`start_${day.key}`).value,
                end: document.getElementById(`end_${day.key}`).value
            };
        }
    });
    return hours;
}

// ═══════════════════════════════════════════════════════════
// NOTIFICATION CONFIG — Show/hide based on selection
// ═══════════════════════════════════════════════════════════

function showNotificationConfig(mode) {
    // Update radio option styling
    document.querySelectorAll('.radio-option').forEach(el => el.classList.remove('active'));
    document.getElementById(`radio-${mode}`).classList.add('active');

    // Show/hide config sections
    document.querySelectorAll('.conditional-section').forEach(el => el.classList.remove('visible'));
    const configEl = document.getElementById(`config-${mode}`);
    if (configEl) configEl.classList.add('visible');
}

// ═══════════════════════════════════════════════════════════
// GOOGLE CALENDAR — OAuth flow
// ═══════════════════════════════════════════════════════════

function connectGoogleCalendar() {
    const calendarId = document.getElementById('gcal_calendar_id').value;
    if (!calendarId) {
        showToast('Please enter your Google Calendar ID first.', 'error');
        return;
    }

    // Build OAuth URL
    const state = btoa(JSON.stringify({
        calendar_id: calendarId,
        timestamp: Date.now()
    }));

    const scopes = [
        'https://www.googleapis.com/auth/calendar.readonly',
        'https://www.googleapis.com/auth/calendar.events'
    ].join(' ');

    const oauthUrl = `https://accounts.google.com/o/oauth2/v2/auth?` +
        `client_id=${encodeURIComponent(CONFIG.GOOGLE_CLIENT_ID)}` +
        `&redirect_uri=${encodeURIComponent(CONFIG.GOOGLE_REDIRECT_URI)}` +
        `&response_type=code` +
        `&scope=${encodeURIComponent(scopes)}` +
        `&access_type=offline` +
        `&prompt=consent` +
        `&state=${encodeURIComponent(state)}`;

    // Open OAuth popup
    const popup = window.open(oauthUrl, 'google-oauth', 'width=600,height=700');

    // Show connecting status
    const statusEl = document.getElementById('calendar-status');
    statusEl.classList.add('visible');
    statusEl.innerHTML = `
        <div style="display:flex;align-items:center;gap:var(--space-sm);">
            <div class="spinner"></div>
            <span class="text-sm">Waiting for Google Calendar authorization...</span>
        </div>
    `;

    // Poll for completion (in production, use postMessage from callback page)
    const checkInterval = setInterval(() => {
        if (popup.closed) {
            clearInterval(checkInterval);
            statusEl.innerHTML = `
                <div class="badge badge-success" style="padding:var(--space-sm) var(--space-md);">
                    ✓ Google Calendar Connected
                </div>
            `;
            showToast('Google Calendar connected successfully!', 'success');
        }
    }, 1000);
}

// ═══════════════════════════════════════════════════════════
// FORM SUBMISSION
// ═══════════════════════════════════════════════════════════

function generateAgencyId(businessName) {
    const slug = businessName
        .toLowerCase()
        .replace(/[^a-z0-9]+/g, '_')
        .replace(/^_|_$/g, '')
        .substring(0, 20);
    const suffix = Math.random().toString(36).substring(2, 6);
    return `${slug}_${suffix}`;
}

async function handleSubmit(e) {
    e.preventDefault();

    if (!validateStep(currentStep)) return;

    const submitBtn = document.getElementById('submit-btn');
    submitBtn.disabled = true;
    submitBtn.innerHTML = '<div class="spinner"></div> Deploying...';

    const businessName = document.getElementById('business_name').value;
    const agencyId = generateAgencyId(businessName);
    const notificationMode = document.querySelector('input[name="notification_mode"]:checked').value;

    // Build the agency payload
    const payload = {
        agency_id: agencyId,
        business_name: businessName,
        vertical: document.getElementById('vertical').value,
        contact_name: document.getElementById('contact_name').value,
        contact_email: document.getElementById('contact_email').value,
        timezone: document.getElementById('timezone').value,
        slot_duration_minutes: parseInt(document.getElementById('slot_duration').value),
        booking_window_days: parseInt(document.getElementById('booking_window').value),
        max_daily_bookings: parseInt(document.getElementById('max_daily').value),
        operating_hours: getOperatingHours(),
        service_types: document.getElementById('service_types').value
            ? document.getElementById('service_types').value.split(',').map(s => s.trim()).filter(Boolean)
            : [],
        gcal_calendar_id: document.getElementById('gcal_calendar_id').value,
        notification_mode: notificationMode,
        custom_greeting: document.getElementById('custom_greeting').value || null,
        custom_bot_instructions: document.getElementById('custom_instructions').value || null,
        email_confirmation_template: document.getElementById('email_template').value || null,
        is_active: true,
        onboarding_completed: false
    };

    // Add notification-specific fields
    if (notificationMode === 'custom_email') {
        payload.custom_email_smtp_host = document.getElementById('smtp_host').value;
        payload.custom_email_smtp_port = parseInt(document.getElementById('smtp_port').value);
        payload.custom_email_smtp_user = document.getElementById('smtp_user').value;
        payload.custom_email_smtp_pass_encrypted = document.getElementById('smtp_pass').value; // Server encrypts
        payload.custom_email_from = document.getElementById('custom_from_email').value;
    } else if (notificationMode === 'custom_webhook') {
        payload.custom_webhook_url = document.getElementById('webhook_url').value;
        payload.custom_webhook_secret = document.getElementById('webhook_secret').value || null;
    }

    try {
        // Submit to Supabase
        const response = await fetch(`${CONFIG.SUPABASE_URL}/rest/v1/agencies`, {
            method: 'POST',
            headers: {
                'apikey': CONFIG.SUPABASE_ANON_KEY,
                'Authorization': `Bearer ${CONFIG.SUPABASE_ANON_KEY}`,
                'Content-Type': 'application/json',
                'Prefer': 'return=representation'
            },
            body: JSON.stringify(payload)
        });

        if (!response.ok) {
            const errorData = await response.json();
            throw new Error(errorData.message || 'Failed to create agency');
        }

        // Trigger n8n onboarding workflow (creates Vapi assistant, etc.)
        try {
            await fetch(`${CONFIG.N8N_WEBHOOK_URL}/webhook/onboard-agency`, {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ agency_id: agencyId, vertical: payload.vertical })
            });
        } catch (webhookErr) {
            console.warn('Onboarding webhook failed (non-critical):', webhookErr);
        }

        // Show success modal
        document.getElementById('confirm-email').textContent = payload.contact_email;
        document.getElementById('confirm-agency-id').textContent = agencyId;
        document.getElementById('success-modal').style.display = 'flex';

    } catch (err) {
        console.error('Submission error:', err);
        showToast(`Error: ${err.message}`, 'error');
        submitBtn.disabled = false;
        submitBtn.innerHTML = '🚀 Deploy Your Bot';
    }
}

// ═══════════════════════════════════════════════════════════
// TOAST NOTIFICATIONS
// ═══════════════════════════════════════════════════════════

function showToast(message, type = 'info') {
    const container = document.getElementById('toast-container');
    if (!container) return;

    const icons = { success: '✓', error: '✕', info: 'ℹ' };
    const toast = document.createElement('div');
    toast.className = `toast toast-${type}`;
    toast.innerHTML = `<span>${icons[type] || 'ℹ'}</span> ${message}`;

    container.appendChild(toast);

    // Auto-remove after 5 seconds
    setTimeout(() => {
        toast.style.opacity = '0';
        toast.style.transform = 'translateX(100%)';
        toast.style.transition = 'all 0.3s ease';
        setTimeout(() => toast.remove(), 300);
    }, 5000);
}

// ═══════════════════════════════════════════════════════════
// DASHBOARD — Data fetching and rendering
// ═══════════════════════════════════════════════════════════

async function loadDashboardData(agencyId) {
    try {
        // Fetch upcoming appointments
        const aptResponse = await fetch(
            `${CONFIG.SUPABASE_URL}/rest/v1/appointments?agency_id=eq.${agencyId}&status=eq.confirmed&appointment_date=gte.${new Date().toISOString().split('T')[0]}&order=appointment_time.asc&limit=20`,
            {
                headers: {
                    'apikey': CONFIG.SUPABASE_ANON_KEY,
                    'Authorization': `Bearer ${CONFIG.SUPABASE_ANON_KEY}`
                }
            }
        );
        const appointments = await aptResponse.json();

        // Fetch recent logs
        const logResponse = await fetch(
            `${CONFIG.SUPABASE_URL}/rest/v1/bookings_log?agency_id=eq.${agencyId}&order=created_at.desc&limit=50`,
            {
                headers: {
                    'apikey': CONFIG.SUPABASE_ANON_KEY,
                    'Authorization': `Bearer ${CONFIG.SUPABASE_ANON_KEY}`
                }
            }
        );
        const logs = await logResponse.json();

        return { appointments, logs };
    } catch (err) {
        console.error('Dashboard data fetch failed:', err);
        return { appointments: [], logs: [] };
    }
}

function renderAppointmentsTable(appointments, containerId) {
    const container = document.getElementById(containerId);
    if (!container || !appointments.length) {
        if (container) container.innerHTML = '<p style="padding:var(--space-xl);text-align:center;color:var(--gray-500);">No upcoming appointments</p>';
        return;
    }

    const rows = appointments.map(apt => {
        const date = new Date(apt.appointment_time);
        const statusClass = apt.status === 'confirmed' ? 'badge-success' :
                           apt.status === 'cancelled' ? 'badge-error' : 'badge-info';
        return `
            <tr>
                <td style="font-weight:500;color:#fff;">${apt.customer_name}</td>
                <td>${apt.customer_phone || '—'}</td>
                <td>${date.toLocaleDateString('en-US', { month: 'short', day: 'numeric' })}</td>
                <td>${date.toLocaleTimeString('en-US', { hour: 'numeric', minute: '2-digit' })}</td>
                <td>${apt.service_type || '—'}</td>
                <td><span class="badge ${statusClass}">${apt.status}</span></td>
            </tr>
        `;
    }).join('');

    container.innerHTML = `
        <table>
            <thead>
                <tr>
                    <th>Customer</th>
                    <th>Phone</th>
                    <th>Date</th>
                    <th>Time</th>
                    <th>Service</th>
                    <th>Status</th>
                </tr>
            </thead>
            <tbody>${rows}</tbody>
        </table>
    `;
}

function calculateMetrics(appointments, logs) {
    const today = new Date().toISOString().split('T')[0];
    const thisMonth = new Date().toISOString().substring(0, 7);

    return {
        totalBookings: appointments.length,
        todayBookings: appointments.filter(a => a.appointment_date === today).length,
        monthlyBookings: appointments.filter(a => a.appointment_date?.startsWith(thisMonth)).length,
        successRate: logs.length > 0
            ? Math.round((logs.filter(l => l.action === 'book_success').length / Math.max(logs.filter(l => l.action === 'book_attempt').length, 1)) * 100)
            : 100,
        avgLatency: logs.filter(l => l.latency_ms).length > 0
            ? Math.round(logs.filter(l => l.latency_ms).reduce((sum, l) => sum + l.latency_ms, 0) / logs.filter(l => l.latency_ms).length)
            : 0,
        totalCalls: logs.filter(l => l.action === 'vapi_call_end').length,
        errors: logs.filter(l => l.status === 'error').length
    };
}

// ═══════════════════════════════════════════════════════════
// INITIALIZATION
// ═══════════════════════════════════════════════════════════

document.addEventListener('DOMContentLoaded', () => {
    // Initialize operating hours picker on onboarding page
    initOperatingHours();

    // Bind form submission
    const form = document.getElementById('onboarding-form');
    if (form) {
        form.addEventListener('submit', handleSubmit);
    }

    // Initialize dashboard if on dashboard page
    const dashboardMain = document.querySelector('.dashboard-main');
    if (dashboardMain) {
        // In production, get agencyId from auth session
        const agencyId = new URLSearchParams(window.location.search).get('agency') || 'demo_dental_001';
        initDashboard(agencyId);
    }
});

async function initDashboard(agencyId) {
    const data = await loadDashboardData(agencyId);
    const metrics = calculateMetrics(data.appointments, data.logs);

    // Update metric cards
    const metricEls = {
        'metric-bookings': metrics.totalBookings,
        'metric-today': metrics.todayBookings,
        'metric-success': `${metrics.successRate}%`,
        'metric-latency': metrics.avgLatency > 0 ? `${metrics.avgLatency}ms` : '—'
    };

    Object.entries(metricEls).forEach(([id, value]) => {
        const el = document.getElementById(id);
        if (el) el.textContent = value;
    });

    // Render appointments table
    renderAppointmentsTable(data.appointments, 'appointments-table');
}

// ═══════════════════════════════════════════════════════════
// ANIMATIONS & INTERACTIVE ELEMENTS
// ═══════════════════════════════════════════════════════════

function initScrollAnimations() {
    const observerOptions = {
        root: null,
        rootMargin: '0px',
        threshold: 0.1
    };

    const observer = new IntersectionObserver((entries, observer) => {
        entries.forEach(entry => {
            if (entry.isIntersecting) {
                entry.target.classList.add('is-visible');
                observer.unobserve(entry.target);
            }
        });
    }, observerOptions);

    document.querySelectorAll('.scroll-reveal').forEach(el => {
        observer.observe(el);
    });
}

function initAccordions() {
    const accordions = document.querySelectorAll('.accordion-btn');
    accordions.forEach(btn => {
        btn.addEventListener('click', function() {
            const expanded = this.getAttribute('aria-expanded') === 'true';
            
            // Close all others
            accordions.forEach(b => {
                b.setAttribute('aria-expanded', 'false');
                b.nextElementSibling.style.maxHeight = null;
            });
            
            // Toggle current
            if (!expanded) {
                this.setAttribute('aria-expanded', 'true');
                const content = this.nextElementSibling;
                content.style.maxHeight = content.scrollHeight + "px";
            }
        });
    });
}

// Bind to DOMContentLoaded
document.addEventListener('DOMContentLoaded', () => {
    initScrollAnimations();
    initAccordions();
});

