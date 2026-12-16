/* Supabase connection for the live content + admin panel.
   Fill both values from Supabase -> Project Settings -> API.
   The anon (public) key is safe to publish: what it can do is limited by the row-level-security rules in supabase/schema.sql.
   While these are empty the site uses its built-in content. */
window.ZH_SB={url:'',key:''};
