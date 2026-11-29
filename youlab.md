# YouLab Groundworkers 실행 및 MCP 연결

YouLab Mac Studio의 `hanjae` 개발 환경(`schera-dev-hanjae` 컨테이너)에서 Groundworkers MCP를 실행하고, 에이전트를 연결하는 안내입니다. **MCP 연결 정보만 필요하다면 [MCP 연결](#mcp-연결)로 이동하세요.**

## TOML 설정

[YouLab 설정 예시](config/groundworkers.youlab.example.toml) 파일을 실행용 동일한 경로(config/ 아래)에 복사 후, 이름을 `groundworkers.youlab.toml`로 수정합니다.

`config/groundworkers.youlab.toml`의 `[connections.cdm_main]`에서 `host`에 DB 서버 접속 주소를, `password`에 DB 비밀번호를 입력합니다. (**YouLab DB 서버 접속 정보는 기연우 또는 김한재에게 문의**)

## 개발 컨테이너에서 실행

```bash
cd ~/groundworkers
uv venv --python 3.12 .venv
uv sync --frozen --no-dev --extra tui --extra embedding-pgvector --extra all_source
source .venv/bin/activate

nohup groundworkers \
  --config-path config/groundworkers.youlab.toml \
  --transport streamable-http --host 0.0.0.0 --port 8000 \
  > groundworkers-mcp.log 2>&1 < /dev/null &
```

## MCP 연결

에이전트를 실행할 컴퓨터에서 YouLab Cloudflare에 연결합니다. (Cloudflare 사용 방법은 Teams의 `schera_notes`를 확인하거나 기연우에게 문의)

| 항목 | 설정값 |
| --- | --- |
| 서버 이름 | `groundworkers` |
| 전송 방식 | Streamable HTTP |
| MCP 주소 | `http://10.210.0.58:8000/mcp` |

위 주소는 `hanjae` 개발 환경에서 실행 중인 MCP 서버의 주소입니다. 다른 환경에서 Groundworkers를 실행했다면 아래 명령의 URL을 해당 MCP 서버 주소로 바꿔 사용하세요.

### Codex CLI

Cloudflare에 연결한 터미널에서 Groundworkers를 등록하고 등록된 서버 목록을 확인합니다. [Codex MCP 문서](https://developers.openai.com/codex/mcp)

```bash
codex mcp add groundworkers --url http://10.210.0.58:8000/mcp
codex mcp list
```

### Claude Code

아래 명령은 현재 사용자의 모든 Claude Code 프로젝트에서 Groundworkers를 사용할 수 있도록 등록합니다. [Claude Code MCP 문서](https://code.claude.com/docs/en/mcp#user-scope)

```bash
claude mcp add --transport http --scope user groundworkers http://10.210.0.58:8000/mcp
claude mcp list
```

### MCP와 CDM 연결 확인

Cloudflare에 연결한 컴퓨터에서 다음 명령으로 MCP와 CDM 연결을 확인할 수 있습니다.

```bash
curl -sS http://10.210.0.58:8000/mcp \
  -H 'Content-Type: application/json' \
  -H 'Accept: application/json, text/event-stream' \
  -d '{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"concept_get","arguments":{"concept_id":201826}}}'
```

응답의 `isError`가 `false`이고 `concept_name`이 `Type 2 diabetes mellitus`이면 CDM 조회가 정상입니다. 임베딩 검색까지 확인하려면 MCP에서 `embedding_search`를 호출하고, 인수로 `{"query":"type 2 diabetes","domain":"Condition","limit":5}`를 전달해 검색 결과가 반환되는지 확인합니다.


## 참조하는 데이터와 모델

| 용도 | YouLab 설정 |
| --- | --- |
| OMOP CDM | PostgreSQL `ohdsi` DB의 `mimiciv` 스키마를 사용합니다. |
| OMOP Vocabulary | PostgreSQL `ohdsi` DB의 `groundworkers_youlab` 스키마에 복사한 vocabulary 테이블을 사용합니다. |
| 임베딩 벡터 | PostgreSQL `ohdsi` DB의 `vocab_embeddings_snowflake` 스키마에 pgvector로 저장합니다. 모델 등록 정보는 같은 DB의 `omop_emb_registry` 스키마에 있습니다. |
| 임베딩 모델 | YouLab Mac Studio 호스트의 Ollama에서 `snowflake-arctic-embed2:q8`을 사용합니다. Snowflake Arctic Embed L v2.0의 `Q8_0` 모델이며, 1024차원 벡터를 생성합니다. `hanjae` 개발 컨테이너에서 사용하는 Ollama 주소는 `http://host.docker.internal:11434`입니다. |
