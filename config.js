// =============================================================
//  Hier trägst du deine Supabase-Daten ein (siehe README.md, Schritt 4).
//  Der "anon public" Schlüssel darf öffentlich sein – die Datenbank ist
//  durch Regeln (Row Level Security) geschützt.
//  NIEMALS den "service_role" Schlüssel oder einen KI-Schlüssel hier eintragen!
// =============================================================
window.APP_CONFIG = {
  SUPABASE_URL: "https://jckwiihcezwfvjxcqywv.supabase.co",
  SUPABASE_ANON_KEY: "sb_publishable_fWGGDSabSTGsCtk5auSftQ_USUgt_nU",

  // Nur intern: Aus "Azra Taskesen" wird beim Anmelden "azra.taskesen@<LOGIN_DOMAIN>".
  // Es werden KEINE E-Mails verschickt. Nach dem ersten Konto nicht mehr ändern!
  LOGIN_DOMAIN: "azubis.pruefungsbogen.app",

  // Diese Person wird beim ersten Registrieren automatisch Admin
  // (muss genauso auch in supabase/schema.sql stehen).
  ADMIN_NAME: "Azra Taskesen",

  APP_NAME: "Prüfungsbogen"
};
