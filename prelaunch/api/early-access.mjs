const BREVO_API = 'https://api.brevo.com/v3';
const MAX_BODY_BYTES = 10_000;

function json(response, status, payload) {
  response.statusCode = status;
  response.setHeader('Content-Type', 'application/json; charset=utf-8');
  response.setHeader('Cache-Control', 'no-store');
  response.end(JSON.stringify(payload));
}

function escapeHtml(value) {
  return value.replace(/[&<>"']/g, (character) => ({
    '&': '&amp;',
    '<': '&lt;',
    '>': '&gt;',
    '"': '&quot;',
    "'": '&#39;',
  })[character]);
}

async function brevo(path, apiKey, options = {}) {
  return fetch(`${BREVO_API}${path}`, {
    ...options,
    signal: AbortSignal.timeout(10000),
    headers: {
      'api-key': apiKey,
      'Content-Type': 'application/json',
      ...options.headers,
    },
  });
}

async function readJsonBody(request) {
  if (request.body !== undefined) {
    if (typeof request.body === 'string') return JSON.parse(request.body);
    return request.body;
  }

  const chunks = [];
  let size = 0;
  for await (const chunk of request) {
    size += chunk.length;
    if (size > MAX_BODY_BYTES) {
      const error = new Error('body-too-large');
      error.code = 'BODY_TOO_LARGE';
      throw error;
    }
    chunks.push(chunk);
  }
  return JSON.parse(Buffer.concat(chunks).toString('utf8'));
}

export default async function handler(request, response) {
  if (request.method !== 'POST') {
    response.setHeader('Allow', 'POST');
    return json(response, 405, { success: false, message: 'Use the sign-up form to join.' });
  }

  const originHeader = request.headers.origin;
  const origin = Array.isArray(originHeader) ? originHeader[0] : originHeader;
  const allowedOrigins = (process.env.ALLOWED_ORIGINS || '')
    .split(',')
    .map((value) => value.trim())
    .filter(Boolean);
  if (!origin || !allowedOrigins.includes(origin)) {
    return json(response, 403, { success: false, message: 'This sign-up request was not accepted.' });
  }

  const apiKey = process.env.BREVO_API_KEY;
  const listId = Number(process.env.BREVO_LIST_ID);
  const fromEmail = process.env.BREVO_FROM_EMAIL || process.env.RESEND_FROM_EMAIL || 'optimallearningplatform@gmail.com';
  const fromName = process.env.BREVO_FROM_NAME || 'OPTIMAL';
  const replyTo = process.env.BREVO_REPLY_TO || process.env.RESEND_REPLY_TO || fromEmail;
  if (!apiKey || !Number.isInteger(listId) || listId <= 0) {
    return json(response, 503, {
      success: false,
      message: 'Sign-up is not ready yet. Please try again later.',
    });
  }

  const contentLength = Number(request.headers['content-length'] || 0);
  if (contentLength > MAX_BODY_BYTES) {
    return json(response, 413, { success: false, message: 'That sign-up is too large.' });
  }

  let data;
  try {
    data = await readJsonBody(request);
  } catch (error) {
    if (error?.code === 'BODY_TOO_LARGE') {
      return json(response, 413, { success: false, message: 'That sign-up is too large.' });
    }
    return json(response, 400, { success: false, message: 'Please check the form and try again.' });
  }
  if (!data || typeof data !== 'object' || Array.isArray(data)) {
    return json(response, 400, { success: false, message: 'Please check the form and try again.' });
  }

  if (typeof data.website === 'string' && data.website.trim()) {
    // Silently accept bot-filled honeypot submissions without storing or mailing them.
    return json(response, 200, { success: true });
  }

  const name = typeof data.name === 'string' ? data.name.trim() : '';
  const email = typeof data.email === 'string' ? data.email.trim().toLowerCase() : '';
  const emailPattern = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
  if (
    !name || name.length > 100 ||
    !email || email.length > 254 || !emailPattern.test(email) ||
    data.consent !== true
  ) {
    return json(response, 400, { success: false, message: 'Please complete every field and agree to receive OPTIMAL updates.' });
  }

  const nameParts = name.split(/\s+/);
  const firstName = nameParts.shift();
  const lastName = nameParts.join(' ');
  const encodedEmail = encodeURIComponent(email);
  let contact;

  try {
    const existingResponse = await brevo(`/contacts/${encodedEmail}`, apiKey);
    if (existingResponse.ok) {
      contact = await existingResponse.json();

      if (contact.emailBlacklisted || contact.listUnsubscribed?.includes(listId)) {
        return json(response, 409, {
          success: false,
          message: 'This email has opted out of OPTIMAL emails. Please use another address or contact us to resubscribe.',
        });
      }

      if (contact.listIds?.includes(listId)) {
        return json(response, 200, { success: true, alreadySignedUp: true });
      }

      const updateResponse = await brevo(`/contacts/${encodedEmail}`, apiKey, {
        method: 'PUT',
        body: JSON.stringify({
          attributes: { FIRSTNAME: firstName, LASTNAME: lastName },
          listIds: [listId],
        }),
      });
      if (!updateResponse.ok) {
        return json(response, 502, { success: false, message: 'We couldn’t save your sign-up just now. Please try again.' });
      }
      contact = { id: contact.id };
    } else if (existingResponse.status === 404) {
      const createResponse = await brevo('/contacts', apiKey, {
        method: 'POST',
        body: JSON.stringify({
          email,
          attributes: { FIRSTNAME: firstName, LASTNAME: lastName },
          listIds: [listId],
        }),
      });
      if (createResponse.status === 409) {
        // Another request may have created the same email between lookup and create.
        return json(response, 200, { success: true, alreadySignedUp: true });
      }
      if (!createResponse.ok) {
        return json(response, 502, { success: false, message: 'We couldn’t save your sign-up just now. Please try again.' });
      }
      contact = await createResponse.json();
    } else {
      return json(response, 502, { success: false, message: 'We couldn’t save your sign-up just now. Please try again.' });
    }

    if (!contact?.id) {
      return json(response, 502, { success: false, message: 'We couldn’t finish your sign-up just now. Please try again.' });
    }

    let welcomeEmailSent = false;
    if (fromEmail && replyTo) {
      const safeName = escapeHtml(name);
      const emailPayload = {
        sender: { email: fromEmail, name: fromName },
        to: [{ email, name }],
        replyTo: { email: replyTo },
        subject: 'Welcome to the OPTIMAL family',
        htmlContent: `<div style="margin:0;background:#0d0b20;padding:36px 16px;font-family:Arial,sans-serif;color:#f7f5ff"><div style="max-width:560px;margin:0 auto;border:1px solid #342e62;border-radius:20px;background:#171431;padding:32px"><p style="margin:0 0 20px;color:#9e8cff;font-size:13px;font-weight:bold;letter-spacing:2px">OPTIMAL</p><h1 style="margin:0 0 16px;font-size:28px">Welcome to the family, ${safeName}.</h1><p style="color:#c4bfd9;line-height:1.7">Thanks for your interest in OPTIMAL. We’re bringing learning, teaching, and research together in one connected experience, and we’re glad you want to follow the journey.</p><p style="color:#c4bfd9;line-height:1.7">We’ll send you occasional updates as OPTIMAL grows. If you no longer want to hear from us, reply to this email and let us know.</p><p style="margin:28px 0 0;color:#9b96b4;font-size:13px">The OPTIMAL team</p></div></div>`,
        textContent: `Welcome to the OPTIMAL family, ${name}.\n\nThanks for your interest in OPTIMAL. We’re bringing learning, teaching, and research together in one connected experience, and we’re glad you want to follow the journey.\n\nWe’ll send you occasional updates as OPTIMAL grows. If you no longer want to hear from us, reply to this email and let us know.\n\nThe OPTIMAL team`,
      };

      try {
        const emailResponse = await brevo('/smtp/email', apiKey, {
          method: 'POST',
          body: JSON.stringify(emailPayload),
        });
        welcomeEmailSent = emailResponse.ok;
      } catch {
        // Keep the saved contact even if Brevo is temporarily unavailable.
      }
    }

    return json(response, 200, { success: true, welcomeEmailSent });
  } catch {
    return json(response, 502, { success: false, message: 'We couldn’t finish your sign-up just now. Please try again.' });
  }
}
