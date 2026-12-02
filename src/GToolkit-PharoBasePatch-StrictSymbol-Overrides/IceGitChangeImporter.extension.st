Extension { #name : #IceGitChangeImporter }

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
IceGitChangeImporter >> ensurePackageFromDirectory: aFileReference inParentNode: aParentNode [
	"The package name comes from a directory name (a String), the package nodes have Symbol keys: look it up by content"
	<gtPharoPatch: #StrictComparison>
	| importer packageName package |

	packageName := version writerClass packageNameFromDirectory: aFileReference.

	"Package already exists"
	((aParentNode includesKey: packageName)
		or: [ aParentNode keys includesSameContentAs: packageName ])
		ifTrue: [ ^ self ].

	package := IcePackage
		named: packageName
		repository: self repository.

	importer := IceMCPackageImporter new
		package: package;
		version: version;
		yourself.
	^ importer importOn: aParentNode
]
