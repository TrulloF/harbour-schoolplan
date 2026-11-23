TARGET = harbour-schoolplan

CONFIG += sailfishapp
CONFIG += sailfishapp_i18n

QT += network

# Keep in sync with Version: in rpm/harbour-schoolplan.spec (and .sfdk/spec)
SCHOOLPLAN_VERSION = 0.2
DEFINES += APP_VERSION=\\\"$$SCHOOLPLAN_VERSION\\\"

# REQUIRED: mapplauncherd finds main() via dlsym
QMAKE_LFLAGS += -rdynamic

SOURCES += src/harbour-schoolplan.cpp \
    src/totp.cpp \
    src/untisnetwork.cpp

HEADERS += src/totp.h \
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
