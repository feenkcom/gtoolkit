Extension { #name : #PackageTag }

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
PackageTag >> basicRenameTo: aString [
	"Tag names are Symbols (#name: converts the name); PackageOrganizer>>#renameTag:to:inPackage: passes the typed new name, a String"
	<gtPharoPatch: #StrictComparison>
	name := aString asSymbol
]
