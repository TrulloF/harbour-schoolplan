#ifndef UNTISNETWORK_H
#define UNTISNETWORK_H

#include <QNetworkAccessManager>
#include <QQmlNetworkAccessManagerFactory>

/*
 * QML's XMLHttpRequest refuses to set the User-Agent header, and some
 * WebUntis front ends (and the public demo server) reject generic or
 * script-like agents. This manager identifies the app honestly.
 */
class UntisNetworkAccessManager : public QNetworkAccessManager
{
    Q_OBJECT
public:
    explicit UntisNetworkAccessManager(QObject *parent = nullptr);

protected:
    QNetworkReply *createRequest(Operation op, const QNetworkRequest &request,
                                 QIODevice *outgoingData = nullptr) override;
};

class UntisNetworkAccessManagerFactory : public QQmlNetworkAccessManagerFactory
{
public:
    QNetworkAccessManager *create(QObject *parent) override;
};

#endif // UNTISNETWORK_H
