Extension { #name : #IceWorkingCopy }

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
IceWorkingCopy >> includesInWorkingCopyPackageNamed: aString [
	"The packages dictionary has String and Symbol keys (both kinds in the same repository): look the name up by content.
	Without strict comparison a hashed miss is final (this runs for every code change, once per repository)"
	<gtPharoPatch: #StrictComparison>
	| aKey |
	aKey := (self packagesDictionary includesKey: aString)
		ifTrue: [ aString ]
		ifFalse: [
			Symbol strictComparison ifFalse: [ ^ false ].
			self packagesDictionary keys
				detect: [ :each | each sameContentAs: aString ]
				ifNone: [ ^ false ] ].
	^ (self packageNamed: aKey) isLoaded
]

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
IceWorkingCopy >> packageNamed: aString [
	"The packages dictionary has String and Symbol keys (both kinds in the same repository): look the name up by content"
	<gtPharoPatch: #StrictComparison>
	^ self packagesDictionary at: aString ifAbsent: [
		self packagesDictionary at: (self packagesDictionary keys
			detect: [ :each | each sameContentAs: aString ]
			ifNone: [ aString ]) ]
]

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
IceWorkingCopy >> packageNamed: aString ifAbsent: aBlock [
	"The packages dictionary has String and Symbol keys (both kinds in the same repository): look the name up by content.
	Without strict comparison a hashed miss is final"
	<gtPharoPatch: #StrictComparison>
	^ self packagesDictionary at: aString ifAbsent: [
		Symbol strictComparison ifFalse: [ ^ aBlock value ].
		self packagesDictionary keys
			detect: [ :each | each sameContentAs: aString ]
			ifFound: [ :aKey | self packagesDictionary at: aKey ]
			ifNone: aBlock ]
]
