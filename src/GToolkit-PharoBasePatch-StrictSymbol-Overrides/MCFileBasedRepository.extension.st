Extension { #name : #MCFileBasedRepository }

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
MCFileBasedRepository >> packageNamed: aName ifPresent: presentBlock ifAbsent: absentBlock [
	"The package names of the files are Strings; Metacello asks with the package names of the baseline, Symbols when the baseline writes #'Foo-Core'"
	<gtPharoPatch: #StrictComparison>
	| versionName |
	versionName := self packageDescriptionsFromReadableFileNames
		               detect: [ :e | e first sameContentAs: aName ]
		               ifNone: [ ^ absentBlock value ].
	^ presentBlock value: (self versionFromFileNamed: versionName last)
]
