Extension { #name : #MCClassTraitDefinition }

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
MCClassTraitDefinition >> tagName: aString [
	"The tag name comes as a String from Tonel and FileTree files and from category conversions: compare it with the root tag name by content"
	<gtPharoPatch: #StrictComparison>

	tagName := (aString notNil and: [ aString sameContentAs: Package rootTagName ])
		           ifTrue: [ nil ]
		           ifFalse: [ aString asSymbol ]
]
