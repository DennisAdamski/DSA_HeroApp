import 'package:dsa_heldenverwaltung/catalog/rules_catalog.dart';
import 'package:dsa_heldenverwaltung/domain/combat_config.dart';
import 'package:dsa_heldenverwaltung/domain/hero_talent_entry.dart';
import 'package:dsa_heldenverwaltung/rules/derived/string_normalize.dart';

// KK-Schadensbonus: truncate((KK - kkBase) / kkThreshold).
int computeTpKk({
  required int kk,
  required int kkBase,
  required int kkThreshold,
}) {
  final threshold = kkThreshold < 1 ? 1 : kkThreshold;
  return (kk - kkBase) ~/ threshold;
}

/// Wirksame TP/KK einer Waffe für den Schadensbonus.
///
/// Zum Grundwert der Waffe ([MainWeaponSlot.kkBase]/
/// [MainWeaponSlot.kkThreshold]) kommen ihre eigene Verbesserung
/// ([MainWeaponSlot.kkBaseMod]/[MainWeaponSlot.kkThresholdMod], z. B.
/// meisterlich geschmiedet) und die Verschiebung aus Waffen- und Großmeister
/// ([meisterschaftBasis]/[meisterschaftSchwelle]). Ein fester
/// Großmeister-Wert ([festBasis]/[festSchwelle]) ersetzt die jeweilige Summe.
/// Die Schwelle bleibt ungekappt; die Aufrufer begrenzen sie wie bisher auf
/// mindestens 1.
///
/// INI/GE rechnet bewusst nicht hiermit, sondern mit den Grundwerten der
/// unveränderten Waffe (siehe `computeIniGe`).
({int basis, int schwelle}) computeWirksameTpKk({
  required MainWeaponSlot slot,
  int meisterschaftBasis = 0,
  int meisterschaftSchwelle = 0,
  int? festBasis,
  int? festSchwelle,
}) {
  final waffenBasis = slot.kkBase + slot.kkBaseMod;
  final waffenSchwelle = slot.kkThreshold + slot.kkThresholdMod;
  return (
    basis: festBasis ?? waffenBasis + meisterschaftBasis,
    schwelle: festSchwelle ?? waffenSchwelle + meisterschaftSchwelle,
  );
}

/// Wirksamer Bruchfaktor einer Waffe: Grund-BF ([MainWeaponSlot.breakFactor],
/// samt Abnutzung) plus Verbesserung der Waffe
/// ([MainWeaponSlot.breakFactorMod], z. B. meisterlich geschmiedet `-1`).
int computeWirksamerBruchfaktor(MainWeaponSlot slot) {
  return slot.breakFactor + slot.breakFactorMod;
}

/// Abnutzung der Waffe: um wie viel der Grund-BF ([MainWeaponSlot.breakFactor])
/// über dem Katalog-BF ([MainWeaponSlot.breakFactorKatalog]) liegt.
///
/// `null`, solange der Katalog-BF nicht erfasst ist. Eine Verbesserung der
/// Waffe ([MainWeaponSlot.breakFactorMod]) zählt nicht als Abnutzung.
int? computeBruchfaktorAbnutzung(MainWeaponSlot slot) {
  final katalog = slot.breakFactorKatalog;
  return katalog == null ? null : slot.breakFactor - katalog;
}

/// Grund-BF, mit dem [slot] den wirksamen Bruchfaktor [wirksam] erreicht.
///
/// Gegenstück zu [computeWirksamerBruchfaktor] für Schreibwege, die den
/// wirksamen BF setzen (Bruchtest, Waffenübersicht); die Verbesserung der
/// Waffe bleibt dabei erhalten.
int bruchfaktorGrundwertFuer(MainWeaponSlot slot, int wirksam) {
  return wirksam - slot.breakFactorMod;
}

// TP-Ausdruck als Wuerfelformel (z. B. "2W6+3").
String buildTpExpression(MainWeaponSlot main, int tpCalc) {
  final count = main.tpDiceCount < 1 ? 1 : main.tpDiceCount;
  if (tpCalc == 0) {
    return '${count}W6';
  }
  final sign = tpCalc > 0 ? '+' : '';
  return '${count}W6$sign$tpCalc';
}

// Prueft ob eine Waffenspezialisierung fuer den gewaehlten Waffentyp vorliegt.
bool hasCombatSpecialization({
  required Map<String, HeroTalentEntry> talents,
  required String talentId,
  required String weaponType,
}) {
  final id = talentId.trim();
  final type = weaponType.trim();
  if (id.isEmpty || type.isEmpty) {
    return false;
  }

  final talentEntry = talents[id];
  if (talentEntry == null) {
    return false;
  }

  final weaponToken = normalizeCombatToken(type);
  if (weaponToken.isEmpty) {
    return false;
  }

  final specs = talentEntry.combatSpecializations.isEmpty
      ? talentEntry.specializations.split(RegExp(r'[\n,;]+'))
      : talentEntry.combatSpecializations;
  for (final raw in specs) {
    final token = normalizeCombatToken(raw);
    if (token.isEmpty) {
      continue;
    }
    if (token == weaponToken) {
      return true;
    }
  }

  return false;
}

// Prueft ob ein Katalogtalent ein Fernkampftalent ist.
bool isRangedCombatTalent(TalentDef? talent) {
  if (talent == null) {
    return false;
  }
  return talent.istFernkampf;
}
