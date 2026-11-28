// Rekordbox Wave: an XDJ-AZ style deck screen and touch browser for Rekordbox.
#include "app/gig.h"
#include "app/install.h"
#include "app/session.h"
#include "app/updater.h"
#include "core/clock.h"
#include "host/rekordbox.h"
#include "core/settings.h"
#include "ui/mainwindow.h"

#include <QApplication>

#include <algorithm>
#include <cmath>

#include <QCommandLineParser>
#include <QDir>
#include <QIcon>
#include <QImageReader>
#include <QPainter>
#include <QPointer>
#include <QScreen>
#include <QSslSocket>
#include <QLoggingCategory>
#include <QStyleFactory>
#include <QSysInfo>
#include <QThread>
#include <QTimer>

Q_LOGGING_CATEGORY(lcMain, "wave")

#ifdef Q_OS_WIN
#include <windows.h>
#endif

namespace {
// While Wave starts (and starts Rekordbox): one calm screen over everything, instead of windows coming and going.
class Splash : public QWidget {
public:
    Splash() : QWidget(nullptr, Qt::SplashScreen | Qt::FramelessWindowHint | Qt::WindowStaysOnTopHint) {
        setAttribute(Qt::WA_DeleteOnClose);
        setAttribute(Qt::WA_ShowWithoutActivating);
        if (QScreen *s = QGuiApplication::primaryScreen()) setGeometry(s->geometry());
    }
    void setText(const QString &text) {
        if (text != text_) { text_ = text; update(); }
    }
    // The loading bar: where starting has got to (0 to 1). It glides there rather than jumping.
    void setProgress(double target) {
        target_ = std::clamp(target, 0.0, 1.0);
        shown_ += (target_ - shown_) * .18;
        if (std::abs(target_ - shown_) < .002) shown_ = target_;
        update();
    }

protected:
    void paintEvent(QPaintEvent *) override {
        QPainter p(this);
        p.fillRect(rect(), QColor("#0d0f12"));
        p.setRenderHint(QPainter::Antialiasing, true);
        const QImage icon(QStringLiteral(":/ui/icon.png"));
        const double h = height(), side = h * .12;
        const QRectF art(width() / 2.0 - side / 2, h * .32, side, side);
        if (!icon.isNull()) p.drawImage(art, icon);
        QFont f(QStringLiteral("Arial"));
        f.setBold(true);
        f.setPixelSize(int(h * .045));
        p.setFont(f);
        p.setPen(Qt::white);
        p.drawText(QRectF(0, art.bottom() + h * .03, width(), h * .07), Qt::AlignCenter, QStringLiteral("REKORDBOX WAVE"));
        f.setBold(false);
        f.setPixelSize(int(h * .022));
        p.setFont(f);
        p.setPen(QColor("#8d96a0"));
        p.drawText(QRectF(0, art.bottom() + h * .11, width(), h * .05), Qt::AlignCenter, text_);
        // The bar, in Rekordbox Wave's blue, under the words.
        const double barW = std::min(width() * .32, h * .55), barH = std::max(4.0, h * .006);
        const QRectF track(width() / 2.0 - barW / 2, art.bottom() + h * .18, barW, barH);
        p.setPen(Qt::NoPen);
        p.setBrush(QColor("#22262c"));
        p.drawRoundedRect(track, barH / 2, barH / 2);
        if (shown_ > 0) {
            p.setBrush(QColor("#1f8fff"));
            p.drawRoundedRect(QRectF(track.left(), track.top(), std::max(barH, track.width() * shown_), barH), barH / 2, barH / 2);
        }
    }

private:
    QString text_ = QStringLiteral("Starting…");
    double target_ = 0, shown_ = 0;

public:
    void finish() { target_ = shown_ = 1; update(); }  // full, as it fades
};
}  // namespace

int main(int argc, char **argv) {
    QApplication::setHighDpiScaleFactorRoundingPolicy(Qt::HighDpiScaleFactorRoundingPolicy::PassThrough);
    QApplication app(argc, argv);
    QApplication::setApplicationName(QStringLiteral("Rekordbox Wave"));
    QApplication::setOrganizationName(QStringLiteral("Rekordbox Wave"));
    QApplication::setApplicationVersion(wave::version());
    QApplication::setStyle(QStyleFactory::create(QStringLiteral("Fusion")));
    QApplication::setWindowIcon(QIcon(QStringLiteral(":/ui/icon.png")));

    QCommandLineParser args;
    args.setApplicationDescription(QStringLiteral("Rekordbox Wave"));
    args.addHelpOption();
    args.addVersionOption();
    const QCommandLineOption demo("demo", "Show labelled synthetic decks instead of Rekordbox's.");
    const QCommandLineOption config("config", "Use a specific settings file.", "file");
    const QCommandLineOption smoke("smoke-test", "Draw the window into <png>, then quit.", "png");
    const QCommandLineOption setup("setup", "Open Rekordbox setup if the supported Rekordbox is missing.");
    const QCommandLineOption installRekordbox("install-rekordbox", "Install the supported Rekordbox now if it is missing.");
    const QCommandLineOption installSelf("install", "Install this Wave in Program Files (run as administrator).");
    const QCommandLineOption replace("replace", "Put this Wave in place of <exe> (an update, as administrator).", "exe");
    const QCommandLineOption uninstall("uninstall", "Remove Rekordbox Wave from this computer.");
    const QCommandLineOption uninstallNow("uninstall-now");
    const QCommandLineOption afterInstall("after-install");
    const QCommandLineOption selfCheck("self-check", "Check this build can read artwork and reach GitHub over HTTPS.");
    const QCommandLineOption page("page", "Open on <page>: settings, browser, or a settings page.", "page");
    const QCommandLineOption applianceMode("appliance", "Wave as the computer's only screen (Windows IoT Enterprise shell): × offers sleep, restart, shut down.");
    args.addOptions({demo, config, smoke, setup, installRekordbox, installSelf, replace, uninstall, uninstallNow, afterInstall, page, selfCheck, applianceMode});
    args.process(app);

    if (args.isSet(selfCheck)) {
        // A static build carries only the plugins it was linked with: JPEG for artwork, a TLS backend for updates.
        const bool jpeg = QImageReader::supportedImageFormats().contains("jpg");
        const bool tls = QSslSocket::supportsSsl();
        fprintf(stdout, "jpeg %d, tls %d (%s)\n", jpeg, tls, qPrintable(QSslSocket::availableBackends().join(", ")));
        return jpeg && tls ? 0 : 1;
    }
    // The installer's halves: no window, an exit code.
    if (args.isSet(installSelf)) return wave::install::runInstall();
    if (args.isSet(replace)) return wave::install::runReplace(args.value(replace));
    if (args.isSet(uninstall)) return wave::install::runUninstall(true);
    if (args.isSet(uninstallNow)) return wave::install::runUninstall(false);

    wave::setAppliance(args.isSet(applianceMode));
    const bool demoMode = args.isSet(demo), smokeTest = args.isSet(smoke);
    const bool logged = wave::setupLogging(wave::logFolder());
    qCInfo(lcMain) << "Rekordbox Wave" << wave::version() << "starting on" << QSysInfo::prettyProductName() << (demoMode ? "(demo)" : "(live)") << (wave::appliance() ? "as the computer's only screen" : "");
    std::unique_ptr<wave::SingleInstance> instance;
    if (!smokeTest && !demoMode) {
        instance = std::make_unique<wave::SingleInstance>();
        // A Wave that just started this one (an update, INSTALL) may still be closing: give it a few seconds.
        for (int i = 0; i < 30 && !instance->primary(); ++i) {
            QThread::msleep(200);
            instance = std::make_unique<wave::SingleInstance>();
        }
        if (!instance->primary()) {
            qCInfo(lcMain) << "Wave is already running: brought it forward";
            return 0;
        }
    }
    wave::Updater::cleanUp();
    wave::Session session(args.isSet(config) ? args.value(config) : wave::settingsFile(), demoMode);
    wave::MainWindow window(&session);
#ifdef Q_OS_WIN
    // The startup screen, until Wave fills its monitor and Rekordbox answers (or plainly won't): then it fades.
    QPointer<Splash> splash;
    if (!args.isSet(smoke)) {
        splash = new Splash;
        splash->show();
        const double began = wave::now();
        auto *poll = new QTimer(&window);
        QObject::connect(poll, &QTimer::timeout, &window, [&session, &window, splash, poll, began] {
            if (!splash) { poll->deleteLater(); return; }
            const double t = wave::now() - began;
            const auto f = session.lastFrame();
            const bool live = f && f->state == wave::host::State::Live;
            const bool noRekordbox = !wave::host::rekordboxPid() && t > 3;
            splash->setText(live ? QStringLiteral("Ready") : session.status().isEmpty() ? QStringLiteral("Starting…") : session.status());
            // Wave up, then Rekordbox found, starting, connected: each a stretch of the bar, creeping on while it waits.
            const auto state = f ? f->state : wave::host::State::Absent;
            const double creep = 1 - std::exp(-t / 12);
            const double progress = live ? 1.0
                                  : state == wave::host::State::Starting || state == wave::host::State::Busy ? .45 + .4 * creep
                                  : wave::host::rekordboxPid() ? .3 + .15 * creep
                                  : .08 + .2 * creep;
            splash->setProgress(noRekordbox && t > 3 ? 1.0 : progress);
            // Above Wave and anything Rekordbox opens while it starts; raised only when something covers it, as raising
            // it again and again made it flicker.
            const HWND own = reinterpret_cast<HWND>(splash->winId());
            const QPoint mid = splash->geometry().center() * splash->devicePixelRatioF();
            if (GetAncestor(WindowFromPoint(POINT{mid.x(), mid.y()}), GA_ROOT) != own)
                SetWindowPos(own, HWND_TOPMOST, 0, 0, 0, 0, SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE);
            if (t < 1.2 || (!live && !noRekordbox && t < 15)) return;
            poll->stop();
            poll->deleteLater();
            splash->finish();
            window.raise();
            window.activateWindow();
            const double from = wave::now();
            auto *fade = new QTimer(splash);
            QObject::connect(fade, &QTimer::timeout, splash, [splash, from] {
                const double a = 1 - (wave::now() - from) / .35;
                if (a <= 0) splash->close();
                else splash->setWindowOpacity(a);
            });
            fade->start(16);
        });
        poll->start(100);
    }
#endif
    window.show();
    if (args.isSet(page)) window.showPage(args.value(page));
    if (instance)
        instance->listen([&window] {
            if (window.isMinimized()) window.showNormal();
            window.raise();
            window.activateWindow();
        });
    if (!logged) qCWarning(lcMain) << "No log file: the settings folder is not writable";
    if (args.isSet(afterInstall))
        QTimer::singleShot(800, &window, [&window] {
            window.showBanner(QStringLiteral("Rekordbox Wave is installed: open it from the Start menu or the desktop from now on."), "info", {}, {}, 12000);
        });
    if (!demoMode && !smokeTest)
        QTimer::singleShot(1200, &window, [&window, &args, setup, installRekordbox] {
            window.firstRun(args.isSet(installRekordbox), args.isSet(setup));
        });
    if (smokeTest)
        QTimer::singleShot(900, &window, [&window, &app, path = args.value(smoke)] {
            QDir().mkpath(QFileInfo(path).absolutePath());
            const bool ok = window.isVisible() && window.grab().save(path);
            window.close();
            app.exit(ok ? 0 : 1);
        });
    return app.exec();
}
