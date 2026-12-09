#include "backend.h"

#include <QFile>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QRandomGenerator>
#include <QSet>
#include <QStringList>

#include <algorithm>
#include <cmath>
#include <limits>

Backend::Backend(QObject *parent) : QObject(parent) {
    QFile file(":/data/elements.json");
    if (!file.open(QIODevice::ReadOnly))
        return;
    const QJsonDocument doc = QJsonDocument::fromJson(file.readAll());
    const QJsonArray array = doc.object().value("elements").toArray();
    for (const QJsonValue &value : array) {
        const QJsonObject object = value.toObject();
        QVariantMap map;
        map["n"] = object.value("n").toInt();
        map["sym"] = object.value("sym").toString();
        map["name"] = object.value("name").toString();
        map["mass"] = object.value("mass").toDouble();
        map["cat"] = object.value("cat").toString();
        map["period"] = object.value("period").toInt();
        map["group"] = object.value("group").isNull() ? -1 : object.value("group").toInt();
        map["x"] = object.value("x").toInt();
        map["y"] = object.value("y").toInt();
        map["cfg"] = object.value("cfg").toString();
        map["phase"] = object.value("phase").toString();
        map["block"] = object.value("block").toString();
        map["discovered"] = object.value("discovered").toString();
        map["appearance"] = object.value("appearance").toString();
        map["namedBy"] = object.value("namedBy").toString();
        map["shells"] = object.value("shells").toArray().toVariantList();
        map["source"] = object.value("source").toString();
        map["summary"] = object.value("summary").toString();

        // Missing measurements are kept as -1 so QML only has one absent-value
        // check (value > 0) instead of a different one for every field.
        auto number = [&](const char *key) {
            const QJsonValue field = object.value(key);
            return field.isDouble() ? field.toDouble() : -1.0;
        };
        map["density"] = number("density");
        map["melt"] = number("melt");
        map["boil"] = number("boil");
        map["electronegativity"] = number("electronegativity");
        map["radius"] = number("radius");
        map["molarHeat"] = number("molarHeat");
        // Electron affinity can legitimately be negative, so it needs a
        // sentinel that no real measurement can reach.
        const QJsonValue affinity = object.value("affinity");
        map["affinity"] = affinity.isDouble() ? affinity.toDouble() : -9999.0;

        m_elements.append(map);
    }
}

void Backend::setSelectedIndex(int index) {
    if (index < -1 || index >= m_elements.size())
        index = -1;
    if (index == m_selectedIndex)
        return;
    m_selectedIndex = index;
    emit selectedChanged();
}

QVariantMap Backend::selected() const {
    if (m_selectedIndex < 0 || m_selectedIndex >= m_elements.size())
        return {};
    return m_elements.at(m_selectedIndex).toMap();
}

void Backend::startQuiz() {
    m_quizActive = true;
    m_quizFinished = false;
    m_quizScore = 0;
    m_quizStreak = 0;
    m_quizBestStreak = 0;
    m_quizNumber = 0;
    m_quizAnswered = false;
    m_quizChosenIndex = -1;
    m_quizCorrectIndex = -1;
    m_quizOptions.clear();
    m_quizTargetIndex = -1;
    buildQuestion();
}

void Backend::buildQuestion() {
    if (m_elements.isEmpty())
        return;

    m_quizNumber++;
    m_quizAnswered = false;
    m_quizChosenIndex = -1;

    // Every round picks a fresh element, and alternates between asking for the
    // name and asking for the symbol so both directions get practised.
    m_quizTargetIndex = QRandomGenerator::global()->bounded(m_elements.size());
    const QVariantMap target = m_elements.at(m_quizTargetIndex).toMap();
    m_quizKind = QRandomGenerator::global()->bounded(2) == 0 ? "symbol" : "name";
    const bool symbolToName = m_quizKind == "symbol";
    m_quizSubject = symbolToName ? target.value("sym").toString() : target.value("name").toString();
    const QString correct = symbolToName ? target.value("name").toString() : target.value("sym").toString();

    QStringList options{correct};
    QSet<QString> used{correct};
    int guard = 0;
    while (options.size() < 4 && guard++ < 500) {
        const QVariantMap candidate =
            m_elements.at(QRandomGenerator::global()->bounded(m_elements.size())).toMap();
        const QString text = symbolToName ? candidate.value("name").toString()
                                          : candidate.value("sym").toString();
        if (used.contains(text))
            continue;
        used.insert(text);
        options.append(text);
    }
    for (int i = options.size() - 1; i > 0; --i) {
        const int j = QRandomGenerator::global()->bounded(i + 1);
        if (i != j)
            options.swapItemsAt(i, j);
    }

    m_quizCorrectIndex = options.indexOf(correct);
    m_quizOptions.clear();
    for (const QString &option : options)
        m_quizOptions.append(option);
    emit quizChanged();
}

void Backend::stopQuiz() {
    if (!m_quizActive && !m_quizFinished)
        return;
    m_quizActive = false;
    m_quizFinished = false;
    m_quizAnswered = false;
    m_quizChosenIndex = -1;
    m_quizCorrectIndex = -1;
    m_quizOptions.clear();
    m_quizTargetIndex = -1;
    emit quizChanged();
}

void Backend::answerQuiz(int option) {
    if (!m_quizActive || m_quizFinished || m_quizAnswered)
        return;
    if (option < 0 || option >= m_quizOptions.size())
        return;

    m_quizAnswered = true;
    m_quizChosenIndex = option;
    if (option == m_quizCorrectIndex) {
        m_quizScore++;
        m_quizStreak++;
        m_quizBestStreak = std::max(m_quizBestStreak, m_quizStreak);
    } else {
        m_quizStreak = 0;
    }
    emit quizChanged();
}

void Backend::nextQuizQuestion() {
    if (!m_quizActive || !m_quizAnswered || m_quizFinished)
        return;
    if (m_quizNumber >= quizRounds()) {
        m_quizFinished = true;
        emit quizChanged();
        return;
    }
    buildQuestion();
}

void Backend::randomElement() {
    if (m_elements.isEmpty())
        return;
    int index = QRandomGenerator::global()->bounded(m_elements.size());
    if (m_elements.size() > 1 && index == m_selectedIndex)
        index = (index + 1) % m_elements.size();
    setSelectedIndex(index);
}

void Backend::moveSelection(int dx, int dy) {
    if (m_elements.isEmpty())
        return;
    if (m_selectedIndex < 0) {
        setSelectedIndex(0);
        return;
    }

    const QVariantMap current = m_elements.at(m_selectedIndex).toMap();
    const int cx = current.value("x").toInt();
    const int cy = current.value("y").toInt();

    int best = -1;
    double bestScore = std::numeric_limits<double>::max();
    for (int i = 0; i < m_elements.size(); ++i) {
        if (i == m_selectedIndex)
            continue;
        const QVariantMap candidate = m_elements.at(i).toMap();
        const int x = candidate.value("x").toInt();
        const int y = candidate.value("y").toInt();
        double score = -1;

        if (dx != 0) {
            if (y != cy)
                continue;
            const int difference = x - cx;
            if (dx > 0 ? difference <= 0 : difference >= 0)
                continue;
            score = std::abs(difference);
        } else if (dy != 0) {
            const int difference = y - cy;
            if (dy > 0 ? difference <= 0 : difference >= 0)
                continue;
            // Prefer the same column, then the nearest row. The gap before the
            // f-block means a neighbour is not always directly above or below.
            score = std::abs(difference) * 100.0 + std::abs(x - cx);
        } else {
            return;
        }

        if (score < bestScore) {
            bestScore = score;
            best = i;
        }
    }

    if (best >= 0)
        setSelectedIndex(best);
}
