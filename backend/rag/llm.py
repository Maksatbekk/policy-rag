"""The only module that talks to an LLM. Switch providers with LLM_PROVIDER in .env."""
from rag.config import ANTHROPIC_API_KEY, LLM_MODEL, LLM_PROVIDER, OLLAMA_MODEL, OLLAMA_URL

MAX_TOKENS = 500
_clients = {}


def _claude(system, user):
    import anthropic
    if "claude" not in _clients:
        if not ANTHROPIC_API_KEY:
            raise RuntimeError("ANTHROPIC_API_KEY is missing in .env")
        _clients["claude"] = anthropic.Anthropic(api_key=ANTHROPIC_API_KEY)
    msg = _clients["claude"].messages.create(
        model=LLM_MODEL,
        max_tokens=MAX_TOKENS,
        # Same as Ollama: temperature 0 for repeatable answers. SDK v1 removed `temperature` from
        # the method signature; the migration guide says to pass it via extra_body for older
        # models such as Haiku 4.5, which still honour it.
        extra_body={"temperature": 0},
        system=system,
        messages=[{"role": "user", "content": user}],
    )
    return msg.content[0].text


def _ollama(system, user):
    import ollama
    if "ollama" not in _clients:
        _clients["ollama"] = ollama.Client(host=OLLAMA_URL)
    resp = _clients["ollama"].chat(
        model=OLLAMA_MODEL,
        messages=[{"role": "system", "content": system},
                  {"role": "user", "content": user}],
        options={
            "temperature": 0,
            "num_ctx": 8192,          # room for rules + 5 passages; default is too small
            "num_predict": MAX_TOKENS,
        },
    )
    return resp["message"]["content"]


PROVIDERS = {"claude": _claude, "ollama": _ollama}


def model_name():
    return OLLAMA_MODEL if LLM_PROVIDER == "ollama" else LLM_MODEL


def generate(system, user):
    if LLM_PROVIDER not in PROVIDERS:
        raise ValueError(f"Unknown LLM_PROVIDER '{LLM_PROVIDER}'. Use one of: {list(PROVIDERS)}")
    return PROVIDERS[LLM_PROVIDER](system, user)
