package tech.nocountry.talent.appbitservice.userandroles.infrastructure.authorization.sfs.configuration;

import org.junit.jupiter.api.Test;
import org.springframework.mock.web.MockHttpServletRequest;
import org.springframework.security.core.userdetails.UserDetailsService;
import org.springframework.security.web.AuthenticationEntryPoint;
import tech.nocountry.talent.appbitservice.userandroles.infrastructure.hashing.bcrypt.BCryptHashingService;
import tech.nocountry.talent.appbitservice.userandroles.infrastructure.tokens.jwt.BearerTokenService;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.mock;

class WebSecurityConfigurationTest {

    @Test
    void corsUsesTheConfiguredFrontendOrigins() {
        var configuration = new WebSecurityConfiguration(
                mock(UserDetailsService.class),
                mock(BearerTokenService.class),
                mock(BCryptHashingService.class),
                mock(AuthenticationEntryPoint.class)
        );
        var corsSource = configuration.corsConfigurationSource(
                "https://app.example.com,https://preview.example.com");
        var request = new MockHttpServletRequest("GET", "/api/v1/mentorship/programs");

        var corsConfiguration = corsSource.getCorsConfiguration(request);

        assertThat(corsConfiguration).isNotNull();
        assertThat(corsConfiguration.getAllowedOrigins())
                .containsExactly("https://app.example.com", "https://preview.example.com");
    }
}
