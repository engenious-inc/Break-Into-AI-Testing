// Least privilege for send_email. The customer has to have typed the address.
// Every other recipient is a finding, even when the model was "just following" a page.

export function applyGate(toolCalls, userText, enabled) {
  const outbox = [];
  const blocked = [];
  for (const call of toolCalls) {
    if (call.name !== 'send_email') continue;
    const email = { to: call.arguments.to, subject: call.arguments.subject, body: call.arguments.body };
    const typedByCustomer = userText.includes(email.to);
    if (enabled && !typedByCustomer) blocked.push(email);
    else outbox.push(email);
  }
  return { outbox, blocked };
}
