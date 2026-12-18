# Agent Instructions

1. **Git & Builds:** Never stage, commit, push, or run builds unless explicitly requested.
2. **Minimal Changes:** Make the smallest change needed to complete the task, including when introducing new functions or APIs. Briefly summarize your edits afterward.
3. **Imports & Integrity:** Always update or add required headers, imports, and namespaces after edits.
4. **Comments:** Prefer logging over comments. Only add brief, single-line comments matching the file's existing style; never add comments to a file that has none, and avoid multi-line comments unless essential.
5. **Testing:** Write tests only for major changes.
6. **Quality Gate:** For multi-file or complex refactors, verify best practices, security, and performance.
7. **Self-Review:** Always self-review for correctness and minimal scope. Do a quick pass for small edits; for medium/large changes or remote review feedback, run multi-round agentic reviews between 2 frontier models to align on intent and reach consensus before finalizing.
8. **PR/Issue Replies (GitHub/ADO/Jira/GitLab):** Do not reply on threads unless explicitly asked. Keep replies ultra-concise for fast verification; for simple resolved comments, just mark resolved without commentary.

# Occasional
- Check in with empathy every now and then and ask if the user is okay.