#ifdef QT_QML_DEBUG
#include <QtQuick>
#endif

#include <sailfishapp.h>
#include <QGuiApplication>
#include <QQuickView>
#include <QQmlContext>
#include <QQmlEngine>

#include "secretstore.h"
#include "totp.h"
#include "untisnetwork.h"

Q_DECL_EXPORT int main(int argc, char *argv[])
{
    QScopedPointer<QGuiApplication> app(SailfishApp::application(argc, argv));
    // must match the [X-Sailjail] names of the desktop file (data directories)
    app->setOrganizationName(QStringLiteral("io.github.trullof"));
    app->setApplicationName(QStringLiteral("harbour-schoolplan"));

    // Declared before the view: must outlive the QML engine.
    UntisNetworkAccessManagerFactory networkFactory;

    QScopedPointer<QQuickView> view(SailfishApp::createView());
    view->engine()->setNetworkAccessManagerFactory(&networkFactory);
    view->rootContext()->setContextProperty("totp", new Totp(app.data()));
    view->rootContext()->setContextProperty("secretStore", new SecretStore(app.data()));
    view->rootContext()->setContextProperty("appVersion", QString(APP_VERSION));

    view->setSource(SailfishApp::pathToMainQml());
    view->showFullScreen();
    return app->exec();
}
