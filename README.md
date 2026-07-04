# EarnVolt

Plataforma de recompensas con gamificación, conectada a Supabase.

## Estructura

```
earvollt/
├── web/                 # Frontend (abrir index.html o desplegar en Vercel/Netlify)
│   ├── index.html
│   ├── assets/styles.css
│   ├── config.example.js
│   └── config.js        # Tus claves (no se sube a GitHub)
└── supabase/
    └── schema.sql       # Base de datos — ejecutar una vez en Supabase
```

## Paso 1: Configurar Supabase (base de datos)

1. Entra a [Supabase Dashboard](https://supabase.com/dashboard) → tu proyecto
2. Ve a **SQL Editor** → **New query**
3. Copia y pega todo el contenido de `supabase/schema.sql`
4. Pulsa **Run** (solo una vez)

## Paso 2: Configurar claves de la app

1. En Supabase: **Project Settings** → **API**
2. Copia la **anon public key** (o publishable key)
3. En la carpeta `web/`, copia `config.example.js` como `config.js`
4. Pega tu clave en `SUPABASE_ANON_KEY`

## Paso 3: Probar en local

Abre `web/index.html` en el navegador, regístrate con un correo y contraseña.

## Paso 4: Hacerte administrador

Después de registrarte, en el **SQL Editor** de Supabase ejecuta:

```sql
update public.profiles set role = 'admin' where username = 'TU_NOMBRE_DE_USUARIO';
```

## Paso 5: Publicar en internet

Sube la carpeta `web/` a [Vercel](https://vercel.com) o [Netlify](https://netlify.com) (arrastra la carpeta o conecta GitHub).

## Seguridad

- **Nunca** subas `config.js` ni `.env` con claves secretas a GitHub
- La clave **anon** es pública (va en el frontend)
- La clave **service_role** solo va en servidores, nunca en el navegador
