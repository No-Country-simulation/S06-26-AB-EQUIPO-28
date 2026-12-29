package tech.nocountry.talent.appbitservice.userandroles.application.internal.eventhandlers;

import lombok.RequiredArgsConstructor;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.CommandLineRunner;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.context.annotation.Profile;
import org.springframework.core.annotation.Order;
import org.springframework.core.env.Environment;
import org.springframework.stereotype.Component;
import tech.nocountry.talent.appbitservice.userandroles.application.internal.commandservices.usecases.SignUpCommandUseCase;
import tech.nocountry.talent.appbitservice.userandroles.domain.exceptions.RoleNotFoundException;
import tech.nocountry.talent.appbitservice.userandroles.domain.model.commands.SignUpCommand;
import tech.nocountry.talent.appbitservice.userandroles.domain.model.valueobjects.Roles;
import tech.nocountry.talent.appbitservice.userandroles.infrastructure.persistence.jpa.repositories.RoleRepository;
import tech.nocountry.talent.appbitservice.userandroles.infrastructure.persistence.jpa.repositories.UserRepository;

import java.util.List;

@Component
@Profile("prod")
@ConditionalOnProperty(prefix = "app.bootstrap-admin", name = {"username", "password"})
@Order(2)
@RequiredArgsConstructor
public class AdminBootstrapRunner implements CommandLineRunner {
    private static final Logger logger = LoggerFactory.getLogger(AdminBootstrapRunner.class);

    private final SignUpCommandUseCase signUpCommandUseCase;
    private final UserRepository userRepository;
    private final RoleRepository roleRepository;
    private final Environment environment;

    @Override
    public void run(String... args) {
        boolean adminExists = userRepository.findAllEager().stream()
                .anyMatch(user -> user.getRolesAsStrings().contains(Roles.ADMIN.name()));
        if (adminExists) {
            logger.info("Skipping bootstrap administrator creation because an ADMIN account already exists.");
            return;
        }

        var adminRole = roleRepository.findByName(Roles.ADMIN)
                .orElseThrow(() -> new RoleNotFoundException(Roles.ADMIN.name()));
        var username = environment.getRequiredProperty("app.bootstrap-admin.username");
        var password = environment.getRequiredProperty("app.bootstrap-admin.password");

        signUpCommandUseCase.handle(SignUpCommand.create(username, password, true, List.of(adminRole)));
        logger.info("Created the initial administrator account from bootstrap configuration.");
    }
}
