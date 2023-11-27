<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="html"/>
<xsl:template match="user">
<p>
Dear <xsl:value-of select="name" />,<br/><br/>

--<br/>
As requested, your password has been reset.<br/>
Here are your authentication credentials:<br/>
username: <xsl:value-of select="email" /><br/>
password: <xsl:value-of select="password" /><br/>
<br/>
You can always change your password in the "Settings" section.
<br/>

Please click here to login and start using the system: <xsl:value-of select="host" />

<br/>
</p>
</xsl:template>
</xsl:stylesheet>

