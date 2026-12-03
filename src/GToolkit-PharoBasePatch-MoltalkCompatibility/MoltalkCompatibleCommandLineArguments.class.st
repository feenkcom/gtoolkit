"
I keep the GT VM's options separate from the image arguments of a working session.
"
Class {
	#name : #MoltalkCompatibleCommandLineArguments,
	#superclass : #CommandLineArguments,
	#instVars : [
		'session',
		'vmOptions'
	],
	#classVars : [
		'Current',
		'CurrentLock'
	],
	#category : #'GToolkit-PharoBasePatch-MoltalkCompatibility-CommandLine'
}

{ #category : #accessing }
MoltalkCompatibleCommandLineArguments class >> current [
	^ CurrentLock
		critical: [ (Current isNil or: [ Current session ~~ Smalltalk session ])
				ifTrue: [ Current := self new ].
			Current ]
]

{ #category : #'class initialization' }
MoltalkCompatibleCommandLineArguments class >> initialize [
	CurrentLock ifNil: [ CurrentLock := Mutex new ]
]

{ #category : #accessing }
MoltalkCompatibleCommandLineArguments >> argumentAt: anIndex [
	^ (arguments at: anIndex) copy
]

{ #category : #accessing }
MoltalkCompatibleCommandLineArguments >> arguments [
	^ arguments collect: [ :each | each copy ]
]

{ #category : #accessing }
MoltalkCompatibleCommandLineArguments >> arguments: anArray [
	self shouldNotImplement
]

{ #category : #testing }
MoltalkCompatibleCommandLineArguments >> hasFlag: aName [
	^ (super hasFlag: aName)
		or: [ (CommandLineArguments withArguments: vmOptions) hasFlag: aName ]
]

{ #category : #initialization }
MoltalkCompatibleCommandLineArguments >> initialize [
	super initialize.
	session := Smalltalk session.
	arguments := arguments asArray collect: [ :each | each copy ].
	vmOptions := Smalltalk vm options collect: [ :each | each copy ]
]

{ #category : #initialization }
MoltalkCompatibleCommandLineArguments >> initializeWithArguments: aCollection [
	super
		initializeWithArguments: (aCollection asArray collect: [ :each | each copy ]).
	session := Smalltalk session.
	vmOptions := #()
]

{ #category : #removing }
MoltalkCompatibleCommandLineArguments >> removeFirst [
	self shouldNotImplement
]

{ #category : #accessing }
MoltalkCompatibleCommandLineArguments >> session [
	^ session
]

{ #category : #accessing }
MoltalkCompatibleCommandLineArguments >> shortOptionAt: aName ifAbsent: aBlock [
	^ (super shortOptionAt: aName ifAbsent: [ ^ aBlock value ]) copy
]
