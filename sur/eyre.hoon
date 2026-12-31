::  /sur/eyre.hoon - minimal eyre molds for the form-POST spike.
::
::  The desk has no eyre sur/mar (the guide's example agent lived in %base),
::  so these are vendored definitions of the exact shapes Eyre delivers.
::  Only what the spike needs: the inbound request and the response types.
::  Mold names carry no face:colon (Vere 4.6 rejects +$ name:face); the
::  agent references them bare. method is the real $? union of atoms so the
::  agent can ?+ on it against %'GET' / %'POST' like the guide does.
::
|%
+$  octs  [p=@ud q=@]
+$  address
  $%  [%ipv4 @if]
      [%ipv6 @is]
  ==
+$  method
  $?  %'CONNECT'
      %'DELETE'
      %'GET'
      %'HEAD'
      %'OPTIONS'
      %'PATCH'
      %'POST'
      %'PUT'
      %'TRACE'
  ==
+$  header-list  (list [key=@t value=@t])
+$  request
  $:  method=method
      url=@t
      =header-list
      body=(unit octs)
  ==
+$  response-header
  $:  status-code=@ud
      headers=header-list
  ==
+$  inbound-request
  $:  authenticated=?
      secure=?
      =address
      =request
  ==
--