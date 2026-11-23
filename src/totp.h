#ifndef TOTP_H
#define TOTP_H

#include <QObject>
#include <QString>

/*
 * Time-based one-time password as used by the WebUntis mobile API.
 *
 * Same algorithm as RFC 6238 (HMAC-SHA1, 6 digits) with one WebUntis quirk:
 * the time step is 30 000 ms of the *client time* that is also sent along
 * with the request, so the server can verify the code without a clock sync.
 */
class Totp : public QObject
{
    Q_OBJECT

public:
    explicit Totp(QObject *parent = nullptr);

    // Code for the given base32 secret at the given time (ms since epoch).
    // Returns 0 if the secret is empty or not valid base32.
    Q_INVOKABLE int code(const QString &base32Secret, double clientTimeMs) const;

    // True if the text decodes as base32 (used to tell secrets from passwords).
    Q_INVOKABLE bool isValidSecret(const QString &text) const;

    static QByteArray decodeBase32(const QString &text, bool *ok = nullptr);
};

#endif // TOTP_H
