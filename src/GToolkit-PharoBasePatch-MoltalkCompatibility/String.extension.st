Extension { #name : #String }

{ #category : #'*GToolkit-PharoBasePatch-MoltalkCompatibility' }
String >> isUnicodeString [
	"Pharo strings are not utf8 encoded"

	^ false
]
