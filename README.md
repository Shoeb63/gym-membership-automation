# Gym Membership Automation System

Workflow automation that handles gym member registration, fee-expiry reminders with payment links, and automatic plan renewal when a payment arrives. Built with **n8n**, **Google Sheets**, and **Razorpay** (test mode).

> **Status: work in progress.** Registration, reminders and payment-based auto-renewal work end to end in Razorpay test mode. WhatsApp delivery and the owner dashboard are not finished yet (see the roadmap).

## What it does

| Workflow | Trigger | What happens |
|---|---|---|
| **WF1 - New Member** | New row from the Google Form | Cleans the data (phone number to `91XXXXXXXXXX`, plan, start date), calculates the expiry date, and appends the member to the `Members` sheet. |
| **WF2 - Daily Reminders** | Schedule, every day at 9 AM IST | Finds members whose plan expires in 3 days, today, or 3 days ago. Creates a unique Razorpay payment link per member, then sets a reminder flag so the same reminder is never sent twice. |
| **WF3 - Payment Webhook** | Razorpay webhook (`order.paid`, `payment_link.paid`) | Verifies the HMAC-SHA256 signature, ignores duplicate deliveries using the gateway payment ID, renews the plan, resets reminder flags, and records the payment in `Payments`. |

## Architecture

```
Google Form -> FormResponses tab -> [WF1] -> Members tab
                                              |
                         [WF2] daily 9 AM  <--+
                              |
                      Razorpay payment link
                              |
                         member pays
                              |
              Razorpay webhook -> [WF3] -> Members (renewed) + Payments (new row)
```

Data lives in one Google Sheet with three tabs: `Members`, `Payments`, `Config` (see [docs/sheet-schema.md](docs/sheet-schema.md)).

## Design decisions

- **Signature verification.** WF3 recomputes the HMAC-SHA256 of the raw request body and rejects the request when it does not match `x-razorpay-signature`.
- **Idempotency.** Razorpay can deliver a webhook more than once. WF3 checks `gateway_payment_id` against the `Payments` tab before renewing.
- **Fair renewal.** The new expiry is counted from the old expiry if the plan is still active, otherwise from today, so early payers do not lose days.
- **Month-end handling.** Adding a month to Jan 31 gives Feb 28, like Excel's `EDATE`, instead of rolling into March.
- **Flexible form parsing.** WF1 matches columns ignoring case and stray spaces, and accepts `dd/mm/yyyy` or `yyyy-mm-dd` dates.
- **Duplicate protection for reminders.** Each reminder type has its own `TRUE`/`FALSE` flag column.

## Setup

1. Create the Google Sheet with the tabs in [docs/sheet-schema.md](docs/sheet-schema.md) and link your Google Form to it (rename the responses tab to `FormResponses`).
2. Run n8n locally (`npm install n8n -g`, or Docker). Set `GENERIC_TIMEZONE=Asia/Kolkata`, `NODE_FUNCTION_ALLOW_BUILTIN=crypto`, and `WEBHOOK_URL` to your public tunnel URL. See [scripts/start-n8n.example.bat](scripts/start-n8n.example.bat).
3. In n8n create credentials: **Google Sheets OAuth2**, **Google Sheets Trigger OAuth2**, and a **Basic Auth** credential holding your Razorpay test Key ID and Key Secret.
4. Import the files from [workflows/](workflows/). In each file replace:
   - `YOUR_GOOGLE_SHEET_ID` with your spreadsheet ID,
   - `YOUR_FORMRESPONSES_GID` with the gid of the FormResponses tab,
   - `YOUR_WEBHOOK_SECRET` (WF3, node *Verify Signature*) with your Razorpay webhook secret.
5. Expose n8n with a tunnel such as ngrok, then in Razorpay (test mode) add a webhook pointing to `https://<your-tunnel>/webhook/razorpay` with the `order.paid` event.
6. Publish WF1 and WF3. Publish WF2 only after the WhatsApp step is added, otherwise it will flag reminders as sent without messaging anyone.

## Roadmap

- [x] Member registration (Google Form to Sheets)
- [x] Daily reminder engine with Razorpay payment links
- [x] Payment webhook with signature check, de-duplication and auto-renewal
- [ ] WhatsApp Cloud API messages (welcome, 3 reminders, payment confirmation)
- [ ] Owner commands over WhatsApp (`paid <name>`, `report`)
- [ ] PIN-protected dashboard (active members, pending fees, tap-to-call)
- [ ] Error-alert workflow
- [ ] Churn prediction (logistic regression) as an optional extension

## Security notes

- Everything here runs in **test mode** with dummy data.
- No API keys, tokens or secrets are stored in this repository. The workflow files contain placeholders only.
- Move the webhook secret into an n8n credential before any real deployment.
- Collect member consent for WhatsApp messages (an opt-in checkbox on the form) before going live.

## Tech stack

n8n, JavaScript (Node.js), Google Sheets / Drive API (OAuth 2.0), Razorpay Payment Links and Webhooks, ngrok.
