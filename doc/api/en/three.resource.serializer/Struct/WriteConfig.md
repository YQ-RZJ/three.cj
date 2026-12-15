# Struct
## struct WriteConfig
```cj
public struct WriteConfig
```


### prop dateTimeFormat: String
```cj
public mut prop dateTimeFormat: String
```


### prop htmlSafe: Bool
```cj
public mut prop htmlSafe: Bool
```


### prop indent: String
```cj
public mut prop indent: String
```


### prop newline: String
```cj
public mut prop newline: String
```


### prop useSpaceAfterSeparators: Bool
```cj
public mut prop useSpaceAfterSeparators: Bool
```


### let compact
```cj
public static let compact: WriteConfig = WriteConfig(_newline: "", _indent: "", _usesSpaceAfterSeparators: false, _htmlSafe: false, _timeFormat: DateTimeFormat.RFC3339)
```


### let pretty
```cj
public static let pretty: WriteConfig = WriteConfig(_newline: "\n", _indent: "    ", _usesSpaceAfterSeparators: true, _htmlSafe: false, _timeFormat: DateTimeFormat.RFC3339)
```


