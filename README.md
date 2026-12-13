# Aehlic public wishlist

This repository hosts the public Aehlic wishlist page. It displays only the book title and author for a random share ID.

## Setup

1. In the Supabase SQL Editor for the project configured in Aehlic, run `setup.sql` from this repository (or `supabase/public_wishlist.sql` from the Aehlic app repository).
2. Keep `supabase-config.js` configured with that same Supabase project URL and its public Publishable (`sb_publishable_…`) or legacy `anon` key. Never use a `service_role` or secret key here.
3. GitHub Pages deploys the page automatically from the `main` branch after each push.

The Supabase table has no direct access grants. Only authenticated Aehlic users can publish or remove their own list; the anonymous read function accepts an unguessable share ID and returns only titles and authors.
