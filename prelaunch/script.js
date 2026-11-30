const menuToggle = document.querySelector('.menu-toggle');
const navigation = document.querySelector('.nav-links');

menuToggle?.addEventListener('click', () => {
  const isOpen = menuToggle.getAttribute('aria-expanded') === 'true';
  menuToggle.setAttribute('aria-expanded', String(!isOpen));
  menuToggle.setAttribute('aria-label', isOpen ? 'Open navigation' : 'Close navigation');
  navigation?.classList.toggle('is-open', !isOpen);
});

navigation?.querySelectorAll('a').forEach((link) => {
  link.addEventListener('click', () => {
    menuToggle?.setAttribute('aria-expanded', 'false');
    menuToggle?.setAttribute('aria-label', 'Open navigation');
    navigation.classList.remove('is-open');
  });
});

const earlyAccessForm = document.querySelector('#earlyAccessForm');
const formStatus = document.querySelector('#formStatus');

earlyAccessForm?.addEventListener('submit', async (event) => {
  event.preventDefault();
  if (!earlyAccessForm.reportValidity()) return;

  const submitButton = earlyAccessForm.querySelector('button[type="submit"]');
  const originalButtonMarkup = submitButton?.innerHTML;
  const formData = new FormData(earlyAccessForm);
  const signup = {
    name: String(formData.get('name') || '').trim(),
    email: String(formData.get('email') || '').trim(),
    consent: formData.get('consent') === 'on',
    website: String(formData.get('website') || '').trim(),
  };

  if (formStatus) {
    formStatus.textContent = '';
    delete formStatus.dataset.state;
  }
  if (submitButton) {
    submitButton.disabled = true;
    submitButton.textContent = 'Joining…';
  }

  const requestController = new AbortController();
  const requestTimeout = window.setTimeout(() => requestController.abort(), 20000);
  try {
    const response = await fetch('/api/early-access', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(signup),
      signal: requestController.signal,
    });
    const result = await response.json().catch(() => ({}));

    if (response.ok && result.alreadySignedUp) {
      earlyAccessForm.reset();
      if (formStatus) {
        formStatus.dataset.state = 'success';
        formStatus.textContent = 'Welcome to the OPTIMAL family! This email is already on the list, so we won’t send a duplicate welcome email. We’ll keep you updated.';
      }
      return;
    }
    if (!response.ok || !result.success) {
      throw new Error(result.message || 'We couldn’t submit your sign-up just now. Please try again.');
    }

    earlyAccessForm.reset();
    if (formStatus) {
      formStatus.dataset.state = 'success';
      formStatus.textContent = result.welcomeEmailSent
        ? 'You’re on the OPTIMAL list! Your welcome email is on its way, and we’ll keep you updated.'
        : 'You’re on the OPTIMAL list! We’ll contact you with updates as OPTIMAL grows. The welcome email couldn’t be sent just now.';
    }
  } catch (error) {
    if (formStatus) {
      formStatus.dataset.state = 'error';
      formStatus.textContent = error?.name === 'AbortError'
        ? 'This sign-up is taking too long. Please check your connection and try again.'
        : error instanceof Error
        ? error.message
        : 'We couldn’t submit your sign-up just now. Please try again.';
    }
  } finally {
    window.clearTimeout(requestTimeout);
    if (submitButton) {
      submitButton.disabled = false;
      submitButton.innerHTML = originalButtonMarkup || 'Join the OPTIMAL family';
    }
  }
});

const contactForm = document.querySelector('#contactForm');
const contactFormStatus = document.querySelector('#contactFormStatus');

contactForm?.addEventListener('submit', (event) => {
  event.preventDefault();
  if (!contactForm.reportValidity()) return;

  const formData = new FormData(contactForm);
  const message = [
    'Hi OPTIMAL, I would like to get in touch.',
    '',
    `Name: ${String(formData.get('contactName') || '').trim()}`,
    `Email: ${String(formData.get('contactEmail') || '').trim()}`,
    '',
    `Message: ${String(formData.get('message') || '').trim()}`,
  ].join('\n');
  const whatsappUrl = `https://wa.me/2349022552642?text=${encodeURIComponent(message)}`;
  const whatsappLink = document.createElement('a');
  whatsappLink.href = whatsappUrl;
  whatsappLink.target = '_blank';
  whatsappLink.rel = 'noopener noreferrer';
  whatsappLink.click();

  if (contactFormStatus) {
    contactFormStatus.textContent = 'WhatsApp should open with your message. Review it there, then tap Send.';
  }
});

const revealItems = document.querySelectorAll('.reveal');
if ('IntersectionObserver' in window && !window.matchMedia('(prefers-reduced-motion: reduce)').matches) {
  revealItems.forEach((item) => item.classList.add('reveal-pending'));
  const observer = new IntersectionObserver((entries, currentObserver) => {
    entries.forEach((entry) => {
      if (entry.isIntersecting) {
        entry.target.classList.add('is-visible');
        currentObserver.unobserve(entry.target);
      }
    });
  }, { threshold: 0.12 });
  revealItems.forEach((item) => observer.observe(item));
} else {
  revealItems.forEach((item) => item.classList.add('is-visible'));
}
