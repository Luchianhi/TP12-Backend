package ma.lab12.products;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.Map;

/**
 * API REST identique pour les trois frameworks :
 * GET /api/products, GET /api/products/{id}, POST /api/products,
 * PUT /api/products/{id}, DELETE /api/products/{id}
 */
@RestController
@RequestMapping("/api/products")
public class ProductController {

    private final ProductRepository repository;

    public ProductController(ProductRepository repository) {
        this.repository = repository;
    }

    @GetMapping
    public List<Product> findAll() {
        return repository.findAll();
    }

    @GetMapping("/{id}")
    public ResponseEntity<?> findOne(@PathVariable Integer id) {
        return repository.findById(id)
                .<ResponseEntity<?>>map(ResponseEntity::ok)
                .orElseGet(ProductController::notFound);
    }

    @PostMapping
    public ResponseEntity<?> create(@RequestBody Product body) {
        if (body.getName() == null || body.getPrice() == null) {
            return ResponseEntity.badRequest().body(Map.of("message", "name et price sont obligatoires"));
        }
        body.setId(null);
        Product saved = repository.save(body);
        return ResponseEntity.status(HttpStatus.CREATED).body(saved);
    }

    @PutMapping("/{id}")
    public ResponseEntity<?> update(@PathVariable Integer id, @RequestBody Product body) {
        return repository.findById(id)
                .<ResponseEntity<?>>map(existing -> {
                    if (body.getName() != null) existing.setName(body.getName());
                    if (body.getPrice() != null) existing.setPrice(body.getPrice());
                    return ResponseEntity.ok(repository.save(existing));
                })
                .orElseGet(ProductController::notFound);
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<?> delete(@PathVariable Integer id) {
        if (!repository.existsById(id)) {
            return notFound();
        }
        repository.deleteById(id);
        return ResponseEntity.noContent().build();
    }

    private static ResponseEntity<?> notFound() {
        return ResponseEntity.status(HttpStatus.NOT_FOUND).body(Map.of("message", "Produit introuvable"));
    }
}
