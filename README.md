# MyAI – The Foundation | Soul 0.03 Free Phone Beta

0.03 moves the phone interface and Soul API to Cloudflare Workers. The Android phone opens the installed-style web app; the Worker calls a real hosted open-weight model and stores orientation, profile, memories and conversation in Cloudflare D1.

## Strict free-only design
- Uses Cloudflare Workers Free + Workers AI free daily allocation + D1 Free.
- Uses Google Gemma 4 26B A4B (@cf/google/gemma-4-26b-a4b-it), which is not among the models listed as requiring a paid Workers plan.
- Cloudflare currently includes 10,000 Workers AI Neurons per day at no charge. On the Workers Free plan, requests stop when the free allowance is exhausted. Do not upgrade to Workers Paid, add prepaid credits, or enable any paid fallback.
- No OpenAI API, paid inference provider, paid hosting, or automatic paid fallback.
- Free quotas and provider terms can change; the service may be unavailable after daily limits are reached.

Official pricing: https://developers.cloudflare.com/workers-ai/platform/pricing/
Official model: https://developers.cloudflare.com/workers-ai/models/gemma-4-26b-a4b-it/
Workers Free plan: https://developers.cloudflare.com/workers/platform/pricing/

## One-time setup — can be done in a phone browser

1. Create a free Cloudflare account and stay on the Workers Free plan. Do not add prepaid AI credits or upgrade.
2. In Cloudflare Dashboard, create a D1 database named myai-foundation. In its SQL console, run the contents of worker/schema.sql.
3. Copy the D1 database ID. Open wrangler.toml in GitHub, replace REPLACE_WITH_D1_DATABASE_ID with that ID, and commit the change to this branch.
4. In Cloudflare, create a Worker secret named MYAI_ACCESS_CODE with a strong private password. If the Worker does not exist yet, first deploy it using the GitHub workflow, then add the secret in the Worker's Settings → Variables and Secrets and redeploy.
5. In GitHub, open the repository Settings → Secrets and variables → Actions. Add CLOUDFLARE_API_TOKEN and CLOUDFLARE_ACCOUNT_ID. The API token should have Workers Scripts Edit and D1 Edit permissions for this account.
6. Open the Actions tab, select Deploy free MyAI phone beta, tap Run workflow, and run it from beta/0.3-free-phone-engine.

Cloudflare's dashboard and GitHub's website both work in a mobile browser. The workflow checks the Worker JavaScript syntax and deploys the app. Do not expose the app until MYAI_ACCESS_CODE is set.
## Open MyAI on Android
After deployment, open the Worker URL (shown by Cloudflare after deployment) in Chrome or Firefox on your phone. Enter your private access code. Use the browser menu's Add to Home screen option to install the PWA.

The phone needs an internet connection. The language model runs on Cloudflare, not on the phone. This is a phone-accessible PWA, not a native APK.

## What 0.03 implements
- Real hosted Gemma 4 inference through Workers AI; no simulated responses.
- Ten-question orientation and generated starting personality profile.
- Persistent profile, memories and conversation in D1.
- Relevant-memory retrieval and recent chat context.
- Private access-code login with signed, expiring sessions.
- Worker-hosted static phone interface and API.
- No paid provider fallback. If the free quota or service is unavailable, MyAI returns an error rather than switching to a paid service.

## Important limits and privacy
This is a single-user beta, not a multi-user product. Use a unique access code, keep it private, and do not share the Worker URL as a public invitation. Cloudflare processes requests and stores the data in your account's D1 database. Review Cloudflare's terms and privacy information before adding sensitive information.

The daily AI free allocation is shared at account level with other Workers AI usage and resets at 00:00 UTC. When exhausted, AI calls stop until reset. Keep the account on Workers Free; upgrading to Workers Paid can introduce charges.

## Tests and acceptance
The existing Python 0.02 test suite does not exercise the deployed Worker, Cloudflare AI binding, D1 or Android browser. 0.03 must not be marked fully tested until the Worker is deployed on the free plan and the following are checked on a real phone:
- Login rejects an incorrect access code.
- Orientation accepts ten answers and creates the starting profile.
- Chat returns a real Gemma response.
- Memories and conversation persist after refresh.
- Requests fail safely when the AI quota is exhausted.
- No billing method, paid plan, paid credits or paid fallback is enabled.

## Version preservation
Soul 0.0, 0.01 and 0.02 remain preserved. This is a separate 0.03 development branch and will receive its own checkpoint only after tests pass. Earlier versions must never be overwritten.