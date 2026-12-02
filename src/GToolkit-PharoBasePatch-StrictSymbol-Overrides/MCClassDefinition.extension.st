Extension { #name : #MCClassDefinition }

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
MCClassDefinition >> tagName: aString [
	"The tag name comes as a String from Tonel and FileTree files and from category conversions: compare it with the root tag name by content"
	<gtPharoPatch: #StrictComparison>

	tagName := (aString notNil and: [ aString sameContentAs: Package rootTagName ])
		           ifTrue: [ nil ]
		           ifFalse: [ aString ifNotNil: [ aString asSymbol ] ]
]

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
MCClassDefinition >> type: aSymbol [
	"FileTree reads the type from properties.json as a String: keep it as a Symbol, as #name: and #packageName: do"
	<gtPharoPatch: #StrictComparison>
	type := (#( #CompiledMethod #CompiledBlock #CompiledCode ) includes: name)
		        ifTrue: [ #compiledMethod ]
		        ifFalse: [ aSymbol ifNotNil: [ :aType | aType asSymbol ] ]
]
