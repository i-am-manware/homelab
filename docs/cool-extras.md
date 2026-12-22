# Cool extras

None of these are installed by the scripts. They are a bit more advanced, so read each project's own instructions.

## YouTube without ads

Pi-hole cannot block YouTube's video ads, because they come from the same place as the videos. One alternative is [Invidious](https://github.com/iv-org/invidious), a private YouTube front end you can host. You lose YouTube's recommendations, and it can break when YouTube changes things.

## Code from anywhere

Install [Claude Code](https://code.claude.com/docs) on your server and use [Remote Control](https://code.claude.com/docs/en/remote-control) to drive it from your phone.

## Chat with your server on WhatsApp

Community projects such as [Rich627/whatsapp-claude-plugin](https://github.com/Rich627/whatsapp-claude-plugin) and [crisandrews/claude-whatsapp](https://github.com/crisandrews/claude-whatsapp) connect WhatsApp to Claude Code.

> ⚠️ These are **not official**. They can read your messages and may run commands on your server, and unofficial WhatsApp connections can get a number banned. Read the code first, and allow only your own number.

## More apps to try

Browse [awesome-selfhosted](https://github.com/awesome-selfhosted/awesome-selfhosted). Add an app by giving it a new block in `docker-compose.yml`.

Or vibe code your own.
