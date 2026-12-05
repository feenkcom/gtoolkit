Extension { #name : #FFIExternalArray }

{ #category : #'*GToolkit-PharoBasePatch-MoltalkCompatibility' }
FFIExternalArray >> utf8Decoded [
	"Produce a String decoding the receiver using UTF-8,
	the recommended encoding for Strings, unless you know what you are doing."

	^ ZnCharacterEncoder utf8 decodeBytes: self
]
