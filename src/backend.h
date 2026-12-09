#pragma once

#include <QObject>
#include <QVariantList>
#include <QVariantMap>

class Backend : public QObject {
    Q_OBJECT
    Q_PROPERTY(QVariantList elements READ elements CONSTANT)
    Q_PROPERTY(int selectedIndex READ selectedIndex WRITE setSelectedIndex NOTIFY selectedChanged)
    Q_PROPERTY(QVariantMap selected READ selected NOTIFY selectedChanged)

    Q_PROPERTY(bool quizActive READ quizActive NOTIFY quizChanged)
    Q_PROPERTY(QString quizKind READ quizKind NOTIFY quizChanged)
    Q_PROPERTY(QString quizSubject READ quizSubject NOTIFY quizChanged)
    Q_PROPERTY(QVariantList quizOptions READ quizOptions NOTIFY quizChanged)
    Q_PROPERTY(int quizCorrectIndex READ quizCorrectIndex NOTIFY quizChanged)
    Q_PROPERTY(int quizChosenIndex READ quizChosenIndex NOTIFY quizChanged)
    Q_PROPERTY(int quizTargetIndex READ quizTargetIndex NOTIFY quizChanged)
    Q_PROPERTY(int quizNumber READ quizNumber NOTIFY quizChanged)
    Q_PROPERTY(int quizScore READ quizScore NOTIFY quizChanged)
    Q_PROPERTY(int quizStreak READ quizStreak NOTIFY quizChanged)
    Q_PROPERTY(int quizBestStreak READ quizBestStreak NOTIFY quizChanged)
    Q_PROPERTY(bool quizAnswered READ quizAnswered NOTIFY quizChanged)
    Q_PROPERTY(bool quizFinished READ quizFinished NOTIFY quizChanged)
    Q_PROPERTY(int quizRounds READ quizRounds CONSTANT)

public:
    explicit Backend(QObject *parent = nullptr);

    QVariantList elements() const { return m_elements; }
    int selectedIndex() const { return m_selectedIndex; }
    void setSelectedIndex(int index);
    QVariantMap selected() const;

    bool quizActive() const { return m_quizActive; }
    QString quizKind() const { return m_quizKind; }
    QString quizSubject() const { return m_quizSubject; }
    QVariantList quizOptions() const { return m_quizOptions; }
    int quizCorrectIndex() const { return m_quizCorrectIndex; }
    int quizChosenIndex() const { return m_quizChosenIndex; }
    int quizTargetIndex() const { return m_quizTargetIndex; }
    int quizNumber() const { return m_quizNumber; }
    int quizScore() const { return m_quizScore; }
    int quizStreak() const { return m_quizStreak; }
    int quizBestStreak() const { return m_quizBestStreak; }
    bool quizAnswered() const { return m_quizAnswered; }
    bool quizFinished() const { return m_quizFinished; }
    static int quizRounds() { return 10; }

    Q_INVOKABLE void startQuiz();
    Q_INVOKABLE void stopQuiz();
    Q_INVOKABLE void answerQuiz(int option);
    Q_INVOKABLE void nextQuizQuestion();
    Q_INVOKABLE void randomElement();
    Q_INVOKABLE void moveSelection(int dx, int dy);

signals:
    void selectedChanged();
    void quizChanged();

private:
    void buildQuestion();

    QVariantList m_elements;
    int m_selectedIndex = -1;

    bool m_quizActive = false;
    QString m_quizKind;
    QString m_quizSubject;
    QVariantList m_quizOptions;
    int m_quizCorrectIndex = -1;
    int m_quizChosenIndex = -1;
    int m_quizTargetIndex = -1;
    int m_quizNumber = 0;
    int m_quizScore = 0;
    int m_quizStreak = 0;
    int m_quizBestStreak = 0;
    bool m_quizAnswered = false;
    bool m_quizFinished = false;
};
