import anthropic
from rag.config import ANTHROPIC_API_KEY, LLM_MODEL

client = anthropic.Anthropic(api_key=ANTHROPIC_API_KEY)
msg = client.messages.create(
    model=LLM_MODEL,
    max_tokens=100,
    messages=[{"role": "user", "content": "Reply with exactly: pipeline ready"}],
)
print(msg.content[0].text)
