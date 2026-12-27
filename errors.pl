# Snowflake wording for error pages (certificate warnings are left as they are)
s/^neterror-page-title = .*/neterror-page-title = This page melted/;
s/^neterror-dns-not-found-title = .*/neterror-dns-not-found-title = Nothing but snow here/;
s/^connectionFailure-title = .*/connectionFailure-title = Couldn’t reach this site/;
s/^fileNotFound-title = .*/fileNotFound-title = That file melted away/;
s/^netTimeout-title = .*/netTimeout-title = This page froze up/;
s/can’t connect to the server at/couldn’t find a server at/g;
s/What can you do about it\?/Things to try/g;
s/Check to make sure you’ve typed the website address correctly and try again in a few moments\./Look for typos in the address, then try again./g;
s/Check your network connection\./Make sure you’re online./g;
s/has permission to access the web \(you might be connected but behind a firewall\)/isn’t blocked by a firewall/g;
