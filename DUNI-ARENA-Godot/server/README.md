# DUNI ARENA 멀티 대전 서버 (Cloudflare Worker)

방 매칭과 메시지 중계만 합니다. 대전 진행과 전투 판정은 호스트 폰이 합니다.

배포:

```
cd server
npm install
npx wrangler login      # Cloudflare 계정으로 로그인
npx wrangler deploy     # https://duni-arena-multi.<계정>.workers.dev
```

게임의 멀티 대전 화면 아래 서버 주소 칸에 배포된 주소(`duni-arena-multi.<계정>.workers.dev`)를 넣습니다.
로컬 시험: `npx wrangler dev` 후 주소 칸에 `ws://<PC IP>:8787`.
