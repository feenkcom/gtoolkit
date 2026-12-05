Extension { #name : #MCWorkingCopy }

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
MCWorkingCopy class >> forPackageNamed: aPackageName [
	"Package names come as Strings (MCPackage) and as Symbols (packages): compare by content"
	<gtPharoPatch: #StrictComparison>
	^ self registry values
		  detect: [ :workingCopy | workingCopy packageName sameContentAs: aPackageName ]
		  ifNone: [ NotFound signalFor: aPackageName in: self ]
]

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
MCWorkingCopy class >> hasPackageNamed: aName [
	"Working copy package names are Strings or Symbols (MCPackage named:); callers pass either: compare by content"
	<gtPharoPatch: #StrictComparison>
	^ self allWorkingCopies anySatisfy: [ :each | each packageName sameContentAs: aName ]
]
