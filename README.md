# aml-common-service

## Email templates

Apply `src/main/java/com/aml/audit/database/email-template.sql` and `src/main/java/com/aml/audit/database/email-delivery.sql` to the local PostgreSQL database before starting the service. The default local connection is `jdbc:postgresql://localhost:5432/common` with the credentials in `application-local.yml`. These scripts create the `common` schema if it does not exist. Store templates as `TEXT`, `HTML`, or `MULTIPART`; use `{{variableName}}` placeholders in the subject and body. A multipart template contains both text and HTML bodies. HTML placeholder values are escaped.

Configure Brevo with `MAIL_API_KEY`, `EMAIL_FROM` (or `spring.mail.useremail`), and optionally `EMAIL_SENDER_NAME` or `BREVO_API_URL`. `MAIL_API_KEY` must be a Brevo API key; the SMTP settings are not used by this REST API integration. Inject `EmailService` to send a template:

```java
emailService.send(new TemplateEmailRequest(
        "SANCTIONS_ALERT",
        "en",
        List.of("recipient@example.com"),
        List.of(),
        List.of(),
        Map.of("caseId", "12345"),
        List.of()));
```

The requested locale falls back to `en`; recipients, CC/BCC, and optional attachments are supplied per send.

### Test email endpoint locally

1. Create the local database if needed, then apply both table scripts (PowerShell):

   ```powershell
   createdb -h localhost -p 5432 -U postgres common
   psql -h localhost -p 5432 -U postgres -d common -f src/main/java/com/aml/audit/database/email-template.sql
   psql -h localhost -p 5432 -U postgres -d common -f src/main/java/com/aml/audit/database/email-delivery.sql
   ```

   If the database already exists, skip `createdb`. Supply the local PostgreSQL password when prompted.

2. Add a test template:

   ```sql
   INSERT INTO common.email_template
       (template_code, template_name, template_format, locale, subject_template, text_body_template)
   VALUES
       ('LOCAL_TEST', 'Local test email', 'TEXT', 'en',
        'Test email for {{name}}', 'Hello {{name}}, this email was sent from the local service.');
   ```

3. Configure `MAIL_API_KEY` with a valid Brevo API key and `EMAIL_FROM` with a verified sender, then start the app with the `local` profile. The endpoint is protected by the configured JWT resource server; use a valid bearer token:

   ```powershell
   $body = @{
       templateCode = "LOCAL_TEST"
       locale = "en"
       to = @("you@example.com")
       variables = @{ name = "Local tester" }
   } | ConvertTo-Json -Depth 10

   Invoke-RestMethod -Method Post `
       -Uri "http://localhost:8084/aml/api/common/v1/email/send" `
       -Headers @{ Authorization = "Bearer <access-token>" } `
       -ContentType "application/json" -Body $body
   ```

   A successful call sends a real email and returns `EMAIL_SENT`. Check `common.email_delivery` for its `SENT` status; if delivery fails, the row contains the failure message. Do not use a production recipient for the test.
