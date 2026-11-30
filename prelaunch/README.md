# OPTIMAL prelaunch page

This is a Vite-powered landing page kept separate from the Flutter app so it can be deployed independently to Vercel. The Vite build packages the page, while the `api` directory contains the server-side sign-up function.

## Preview locally

The page can be previewed with a static file server, but form submissions need the Vercel Function in `api/early-access.mjs`, so a static server alone will not submit or send email.

## Vercel setup

Deploy this folder to the existing Vercel project. Vercel should detect Vite, run `npm run build`, and serve the generated `dist` directory. Keep the `api` directory at the project root so the sign-up function is deployed alongside the page. Do not change the Flutter project's Firebase Hosting configuration for this landing page.

## Early-access sign-up setup

The sign-up form stays on the OPTIMAL page. Its Vercel Function saves each consenting contact to the Brevo list for OPTIMAL early access, then attempts to send a welcome email. If email delivery fails, the contact remains saved and the form still confirms the sign-up. Keep the Brevo API key in Vercel environment variables; never put it in browser code. You can later send development updates to the saved list using Brevo campaigns.

Set these variables in the Vercel project for the environments you use:

- `BREVO_API_KEY`: a Brevo API key with permission to manage contacts and send transactional email.
- `BREVO_LIST_ID`: the numeric ID of the Brevo contact list for OPTIMAL early access.
- `ALLOWED_ORIGINS`: comma-separated exact origins allowed to submit, such as `https://your-domain.com`.
- `BREVO_FROM_EMAIL`: the verified OPTIMAL sender email address. Defaults to `optimallearningplatform@gmail.com` if omitted; that address must be verified as a sender in Brevo.
- `BREVO_FROM_NAME`: optional sender display name (defaults to `OPTIMAL`).
- `BREVO_REPLY_TO`: an inbox where people can reply to the welcome email or ask to opt out; defaults to the sender address if omitted.

Create the OPTIMAL Early Access list in Brevo and set its numeric list ID before configuring these variables. The sender must be created and verified in Brevo. For dependable public delivery, use an email address on an OPTIMAL-owned domain and authenticate that domain with Brevo. The function also recognizes legacy `RESEND_FROM_EMAIL` and `RESEND_REPLY_TO` values as fallbacks. For local end-to-end previews, use Vercel’s local development server with the same environment variables; a static Python server only previews the form layout.

## Before public release

- Choose the public domain and connect it to the Vercel project.
- Configure the Brevo variables above and test a real sign-up and welcome email after deploying the Vercel project.
- Add rate limiting or a CAPTCHA before opening the sign-up to broad public traffic.
- Review the draft policies in `policies.html` against the final data practices and get local legal review before a broad public launch.
- Review feature descriptions and screenshots against the features available to invited testers.
- Add a social link or launch-update channel if OPTIMAL has one.

The prelaunch page is deployed on Vercel. New code changes require a new deployment to take effect.
