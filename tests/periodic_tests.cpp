#include <QDir>
#include <QFile>
#include <QTemporaryDir>
#include <QtTest>

#include "backend.h"
#include "theme.h"
#include "translator.h"

class PeriodicTests : public QObject {
    Q_OBJECT

private slots:
    void backendLoadsElements()
    {
        Backend backend;
        QCOMPARE(backend.elements().size(), 118);
        QCOMPARE(backend.selectedIndex(), -1);
    }

    void backendLoadsLearningData()
    {
        Backend backend;
        const QVariantMap hydrogen = backend.elements().first().toMap();
        QCOMPARE(hydrogen.value("shells").toList(), (QVariantList{1}));
        QVERIFY(hydrogen.value("melt").toDouble() > 13);
        QVERIFY(!hydrogen.value("summary").toString().isEmpty());

        const QVariantMap iron = backend.elements().at(25).toMap();
        QCOMPARE(iron.value("sym").toString(), QString("Fe"));
        QCOMPARE(iron.value("shells").toList(), (QVariantList{2, 8, 14, 2}));
        QVERIFY(iron.value("density").toDouble() > 7);
        QVERIFY(iron.value("electronegativity").toDouble() > 1);
    }

    void backendSelectsElement()
    {
        Backend backend;
        backend.setSelectedIndex(0);
        QCOMPARE(backend.selectedIndex(), 0);
        QVERIFY(!backend.selected().isEmpty());
        QCOMPARE(backend.selected().value("sym").toString(), QString("H"));
        backend.setSelectedIndex(-1);
        QVERIFY(backend.selected().isEmpty());
    }

    void backendMovesSelectionSpatially()
    {
        Backend backend;
        backend.setSelectedIndex(0); // Hydrogen
        backend.moveSelection(1, 0);
        QCOMPARE(backend.selected().value("sym").toString(), QString("He"));
        backend.moveSelection(0, 1);
        QCOMPARE(backend.selected().value("sym").toString(), QString("Ne"));
        backend.moveSelection(-1, 0);
        QCOMPARE(backend.selected().value("sym").toString(), QString("F"));
        backend.setSelectedIndex(0);
        backend.moveSelection(0, -1); // nothing above hydrogen
        QCOMPARE(backend.selected().value("sym").toString(), QString("H"));
    }

    void backendPicksRandomElement()
    {
        Backend backend;
        backend.setSelectedIndex(0);
        backend.randomElement();
        QVERIFY(backend.selectedIndex() >= 0);
        QVERIFY(backend.selectedIndex() < backend.elements().size());
        QVERIFY(backend.selectedIndex() != 0);
    }

    void quizRunsTenRounds()
    {
        Backend backend;
        backend.startQuiz();
        QVERIFY(backend.quizActive());
        QCOMPARE(backend.quizNumber(), 1);
        QCOMPARE(backend.quizOptions().size(), 4);
        QVERIFY(backend.quizCorrectIndex() >= 0);
        QVERIFY(backend.quizCorrectIndex() < 4);
        QCOMPARE(backend.quizScore(), 0);

        for (int round = 1; round <= Backend::quizRounds(); ++round) {
            QCOMPARE(backend.quizNumber(), round);
            QVERIFY(!backend.quizAnswered());
            backend.answerQuiz(backend.quizCorrectIndex());
            QVERIFY(backend.quizAnswered());
            QCOMPARE(backend.quizScore(), round);
            QCOMPARE(backend.quizStreak(), round);
            backend.nextQuizQuestion();
        }

        QVERIFY(backend.quizFinished());
        QCOMPARE(backend.quizBestStreak(), Backend::quizRounds());
        backend.stopQuiz();
        QVERIFY(!backend.quizActive());
        QVERIFY(!backend.quizFinished());
    }

    void quizRecordsWrongAnswers()
    {
        Backend backend;
        backend.startQuiz();
        const int wrong = (backend.quizCorrectIndex() + 1) % 4;
        backend.answerQuiz(wrong);
        QCOMPARE(backend.quizScore(), 0);
        QCOMPARE(backend.quizStreak(), 0);
        QCOMPARE(backend.quizChosenIndex(), wrong);
        QVERIFY(backend.quizAnswered());
        backend.nextQuizQuestion();
        QCOMPARE(backend.quizNumber(), 2);
    }

    void themeFallsBack()
    {
        QTemporaryDir dir;
        Theme theme(dir.path());
        QCOMPARE(theme.accent(), QString("#FFD60A"));
        QCOMPARE(theme.accentForeground(), QString("black"));
    }

    void themeReadsAccent()
    {
        QTemporaryDir dir;
        QDir(dir.path()).mkpath("theme");
        QFile colors(dir.path() + "/theme/colors.toml");
        QVERIFY(colors.open(QIODevice::WriteOnly));
        colors.write("accent = \"#112233\"\n");
        colors.close();

        Theme theme(dir.path());
        QCOMPARE(theme.accent(), QString("#112233"));
        QCOMPARE(theme.accentForeground(), QString("white"));
    }

    void themeFollowsHyprlandRounding()
    {
        QTemporaryDir dir;
        const QString response = dir.filePath("response.json"), command = dir.filePath("hyprctl");
        auto write = [](const QString &path, const QByteArray &data) {
            QFile file(path);
            return file.open(QIODevice::WriteOnly) && file.write(data) == data.size();
        };
        QVERIFY(write(command, "#!/bin/sh\ncat '" + response.toUtf8() + "'\n"));
        QVERIFY(QFile::setPermissions(command, QFile::ReadOwner | QFile::WriteOwner | QFile::ExeOwner));
        QVERIFY(write(response, "{\"int\":0}"));

        Theme theme(dir.path(), nullptr, command);
        QCOMPARE(theme.radius(), 0);
        QVERIFY(write(response, "{\"int\":6}"));
        QTRY_COMPARE(theme.radius(), 6);
    }

    void translatorFallsBackToEnglish()
    {
        QTemporaryDir dir;
        Translator translator(dir.path() + "/language", dir.path());
        QCOMPARE(translator.language(), QString("en"));
        QVERIFY(translator.translate("Main", "Save").isNull());
    }

    void translatorFollowsTheLanguageFile()
    {
        QTemporaryDir dir;
        auto write = [](const QString &path, const QByteArray &contents) {
            QFile file(path);
            QVERIFY(file.open(QIODevice::WriteOnly));
            file.write(contents);
        };
        write(dir.path() + "/language", "pt-BR\n");
        write(dir.path() + "/pt.json", R"({"Save": "Guardar", "Open": "Abrir"})");
        write(dir.path() + "/pt-BR.json", R"({"Save": "Salvar"})");

        Translator translator(dir.path() + "/language", dir.path());
        QCOMPARE(translator.language(), QString("pt-BR"));
        QCOMPARE(translator.translate("Main", "Save"), QString("Salvar"));
        QCOMPARE(translator.translate("Main", "Open"), QString("Abrir"));
        QVERIFY(translator.translate("Main", "Quit").isNull());
    }

private:
};

QTEST_MAIN(PeriodicTests)
#include "periodic_tests.moc"