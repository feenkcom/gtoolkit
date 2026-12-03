Extension { #name : #ClapCommandSpec }

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol' }
ClapCommandSpec >> gtStrictSymbolComparisonOption [
	"Accept --strictSymbolComparison on GT command lines: GtStrictSymbolComparisonFlag class>>#startUp: reads it from the arguments"

	<gtClapGlobalOptions>
	self
		add: ((ClapFlag id: #strictSymbolComparison)
				description: 'Compare Strings and Symbols strictly (in an image where GtStrictSymbolInstallation>>#enableStrictSymbolComparison was run)')
]
