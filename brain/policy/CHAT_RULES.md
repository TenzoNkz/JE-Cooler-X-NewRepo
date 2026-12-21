# Child Conversation Rules

Each Child workspace has an independent owner-message counter with a maximum of ten messages. A genuinely new conversation starts at 1/10; recovered conversations preserve their current counter from the live checkpoint. Assistant replies do not consume owner-message slots.

Use the matching exact starter command: Diskusi!, Eksekusi Code Full!, or Eksekusi Build App!. Never publish a retired Perbaiki! route.

For each response, persist an evidence-backed checkpoint in the authorized operations record when the active package permits it. Preserve earlier checkpoint history. Do not invent validation results, silently reuse an old run or trigger, or claim an emulator test passed when it was skipped/cancelled.

Fix routine in-scope source, test, workflow and documentation failures autonomously. Stop only at a real scope, permission, protected security/safety or owner-decision boundary. Continue independent work while a separate stage is being repaired.

 
## DEC-BRAIN-031 — one JE Cooler X Agent; three ChatGPT chats remain

One Agent conversation is bound to JE-Cooler-X-NewRepo. Its Diskusi, Code Full and Build App modes are internal to that local chat. Load the local Agent prompt/state and never create role-based Agent subchats or assume another repository's identity. Parent execution may act only through a current exact READY Parent package naming this repo. Local task slots and fail-closed JE security/app-identity controls remain authoritative.

Agent state starts CHAT_CREATED=false / NOT STARTED / 0 / NONE. Its monotonic counter counts every owner message once across local modes, has no fixed 10-message cap and remains subject to platform limits. ChatGPT retains three independent Child conversations with existing starters and maximum-10 counters.
