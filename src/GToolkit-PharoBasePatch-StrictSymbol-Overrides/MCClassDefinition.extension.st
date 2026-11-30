Extension { #name : #MCClassDefinition }

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
MCClassDefinition >> type: aSymbol [
	"FileTree reads the type from properties.json as a String: keep it as a Symbol, as #name: and #packageName: do"
	<gtPharoPatch: #StrictComparison>
	type := (#( #CompiledMethod #CompiledBlock #CompiledCode ) includes: name)
		        ifTrue: [ #compiledMethod ]
		        ifFalse: [ aSymbol ifNotNil: [ :aType | aType asSymbol ] ]
]
