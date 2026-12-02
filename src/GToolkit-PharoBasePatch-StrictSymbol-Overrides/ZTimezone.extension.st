Extension { #name : #ZTimezone }

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
ZTimezone class >> id: id [
	"Return the timezone identified by id, either from cache or loading it if necessary.
	See #timezoneIdentifiers for the list of available identifiers. id is case sensitive."
	"The id is usually a String, the aliases are Symbols: compare by content"
	<gtPharoPatch: #StrictComparison>
	
	(self gmtAliases includesSameContentAs: id) 
		ifTrue: [ ^ self gmt ].
	(self centralEuropeanAliases includesSameContentAs: id) 
		ifTrue: [ ^ self defaultZoneCET ] .

	^ self timezones
		at: id
		ifAbsentPut: [ self readTimezoneWithId: id ]
]
