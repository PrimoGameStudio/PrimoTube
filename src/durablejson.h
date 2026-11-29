#pragma once

#include <QByteArray>
#include <QString>

// Shared persistence policy for the local JSON stores (history, favorites,
// subscriptions). Writes are atomic and owner-only; reads are size-bounded.
namespace DurableJson {

// Writable config directory for this app, created on demand.
QString configDir();

// Absolute path of <name>.json inside configDir().
QString filePath(const QString &name);

// Reads a bounded file. Returns an empty array when it is missing,
// unreadable, or larger than maxBytes.
QByteArray read(const QString &name, int maxBytes);

// True when the store file exists. Used to distinguish "no store yet" (which
// may need legacy migration) from a present-but-empty/oversized/corrupt file
// (which must never be overwritten with stale legacy data).
bool exists(const QString &name);

// Atomically writes bytes via QSaveFile with owner-only permissions.
// Returns false and fills `error` on failure.
bool write(const QString &name, const QByteArray &bytes, QString *error = nullptr);

// One-time migration: reads a legacy QSettings value from the old
// PrimoTube.conf store. Returns an empty array when it is absent.
QByteArray legacyValue(const QString &key);

// Removes the legacy key after a successful migration so it cannot
// resurrect old data if the JSON store is later deleted or corrupted.
void clearLegacyValue(const QString &key);

} // namespace DurableJson
