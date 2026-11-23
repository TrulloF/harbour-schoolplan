#include "untisnetwork.h"

#include <QNetworkRequest>

UntisNetworkAccessManager::UntisNetworkAccessManager(QObject *parent)
    : QNetworkAccessManager(parent)
{
}

QNetworkReply *UntisNetworkAccessManager::createRequest(Operation op,
                                                        const QNetworkRequest &request,
                                                        QIODevice *outgoingData)
{
    QNetworkRequest req(request);
    req.setRawHeader("User-Agent", "harbour-schoolplan/0.1 (SailfishOS)");
    return QNetworkAccessManager::createRequest(op, req, outgoingData);
}

QNetworkAccessManager *UntisNetworkAccessManagerFactory::create(QObject *parent)
{
    return new UntisNetworkAccessManager(parent);
}
