TARGET = harbour-schoolplan

CONFIG += sailfishapp
CONFIG += sailfishapp_i18n

QT += network

# The version lives only in the spec (Version:). qmake runs in the build
# engine, so it can read the spec from the source tree.
SCHOOLPLAN_VERSION = $$system("grep -m1 '^Version:' $$_PRO_FILE_PWD_/rpm/harbour-schoolplan.spec | tr -s ' ' | cut -d' ' -f2 | tr -cd '[:alnum:].'")
isEmpty(SCHOOLPLAN_VERSION): error("Could not read Version: from rpm/harbour-schoolplan.spec")
DEFINES += APP_VERSION=\\\"$$SCHOOLPLAN_VERSION\\\"

# Sailfish Secrets: plain LIBS/INCLUDEPATH (PKGCONFIG would disturb sailfishapp)
LIBS += -lsailfishsecrets
INCLUDEPATH += /usr/include/Sailfish

# REQUIRED: mapplauncherd finds main() via dlsym
QMAKE_LFLAGS += -rdynamic

SOURCES += src/harbour-schoolplan.cpp \
    src/totp.cpp \
    src/secretstore.cpp \
    src/untisnetwork.cpp

HEADERS += src/totp.h \
    src/secretstore.h \
    src/untisnetwork.h

DISTFILES += qml/harbour-schoolplan.qml \
    qml/cover/CoverPage.qml \
    qml/components/* \
    qml/js/* \
    qml/pages/*.qml \
    rpm/harbour-schoolplan.spec \
    translations/*.ts \
    harbour-schoolplan.desktop

SAILFISHAPP_ICONS = 86x86 108x108 128x128 172x172

TRANSLATIONS += translations/harbour-schoolplan.ts \
    translations/harbour-schoolplan-de.ts
