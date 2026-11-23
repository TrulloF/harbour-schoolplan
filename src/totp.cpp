#include "totp.h"

#include <QMessageAuthenticationCode>
#include <QCryptographicHash>

Totp::Totp(QObject *parent) : QObject(parent)
{
}

QByteArray Totp::decodeBase32(const QString &text, bool *ok)
{
    QByteArray out;
    quint32 buffer = 0;
    int bits = 0;
    bool valid = true;
    int digits = 0;

    const QString upper = text.toUpper();
    for (int i = 0; i < upper.size(); ++i) {
        const ushort c = upper.at(i).unicode();
        int value;
        if (c >= 'A' && c <= 'Z')
            value = c - 'A';
        else if (c >= '2' && c <= '7')
            value = c - '2' + 26;
        else if (c == ' ' || c == '-' || c == '=')
            continue;                       // tolerated separators / padding
        else {
            valid = false;
            break;
        }
        ++digits;
        buffer = (buffer << 5) | quint32(value);
        bits += 5;
        if (bits >= 8) {
            bits -= 8;
            out.append(char((buffer >> bits) & 0xFF));
        }
    }

    if (digits == 0)
        valid = false;
    if (ok)
        *ok = valid;
    return valid ? out : QByteArray();
}

bool Totp::isValidSecret(const QString &text) const
{
    bool ok = false;
    decodeBase32(text, &ok);
    return ok;
}

int Totp::code(const QString &base32Secret, double clientTimeMs) const
{
    bool ok = false;
    const QByteArray key = decodeBase32(base32Secret, &ok);
    if (!ok || key.isEmpty())
        return 0;

    const quint64 counter = quint64(clientTimeMs) / 30000ULL;
    QByteArray message(8, 0);
    for (int i = 7; i >= 0; --i)
        message[i] = char((counter >> ((7 - i) * 8)) & 0xFF);

    const QByteArray hash = QMessageAuthenticationCode::hash(message, key, QCryptographicHash::Sha1);
    const int offset = hash.at(19) & 0x0F;
    const quint32 binary =
            ((quint32(quint8(hash.at(offset)))     & 0x7F) << 24) |
            ((quint32(quint8(hash.at(offset + 1))) & 0xFF) << 16) |
            ((quint32(quint8(hash.at(offset + 2))) & 0xFF) << 8)  |
             (quint32(quint8(hash.at(offset + 3))) & 0xFF);
    return int(binary % 1000000U);
}
