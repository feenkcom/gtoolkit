Extension { #name : #IceRepositoryProperties }

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
IceRepositoryProperties >> ensureDefaultProperties [
	"The format key is #format when Iceberg wrote the file and 'format' in a JSON-style file: keep the existing key"
	<gtPharoPatch: #StrictComparison>
	properties at: self formatKey ifAbsentPut: [ self writerClass id ]
]

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
IceRepositoryProperties >> formatKey [
	"Answer the existing key of the format, a Symbol (written by Iceberg) or a String (a JSON-style file), else #format"
	<gtPharoPatch: #StrictComparison>
	^ self properties keys
		detect: [ :each | each sameContentAs: #format ]
		ifNone: [ #format ]
]

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
IceRepositoryProperties >> writerClass [
	"The format key and value are Symbols when Iceberg wrote the file and Strings in a JSON-style file: look up the key of either kind
	and compare the writer ids by content, or FileTree repositories get the Tonel writer"
	<gtPharoPatch: #StrictComparison>
	^ self properties
		at: self formatKey
		ifPresent: [ :v | TIceRepositoryWriter users detect: [ :each | each id sameContentAs: v ] ]
		ifAbsent: [ 
			commitish project isInvalid
				ifFalse: [ IceLibgitRepository defaultFileFormat ]
				ifTrue: [ TIceRepositoryWriter users
					detect: #isLegacyDefault
					ifNone: [ Smalltalk at: #IceLibgitFiletreeWriter ] ]  ]

]
