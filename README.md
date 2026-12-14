# Meu Repertório

App web para guardar cifras e montar listas de músicas, feito para usar no tablet.
As músicas ficam salvas no aparelho e funcionam sem internet. Com o código da família,
são sincronizadas entre os aparelhos (menu ☰ → Sincronizar aparelhos).

## Publicar (grátis)

O site precisa estar em **https** para instalar na tela inicial, funcionar sem internet e manter a tela ligada.

**Netlify (mais fácil):** entre em https://app.netlify.com/drop e arraste a pasta `repertorio`. Ele te dá um link.

**GitHub Pages:** crie um repositório, envie os arquivos desta pasta e ative *Settings → Pages*.

## Instalar no tablet

1. Abra o link no **Chrome** do tablet.
2. Menu ⋮ → **Adicionar à tela inicial** / **Instalar app**.
3. Ele abre como um aplicativo, em tela cheia, e funciona sem internet.

## Importante

- As músicas ficam guardadas **no navegador do tablet**. Se limparem os dados do Chrome, elas somem.
  Use **☰ → Salvar cópia de segurança** de vez em quando e guarde o arquivo (Drive, WhatsApp, etc.).
- Ao publicar uma versão nova, troque `repertorio-v4` em `sw.js` (ex.: `repertorio-v5`) para o tablet atualizar.

## Sincronização

- Banco: projeto Supabase `repertorio`, função `sync_repertorio` (veja `banco.sql`). As tabelas não têm acesso direto.
- O banco guarda só o hash do código. **Nunca coloque o código neste repositório**, que é público.
- Se duas pessoas mudam a mesma música, vale a mudança mais recente.

## Testar no computador

```
npx http-server repertorio -p 5173
```
