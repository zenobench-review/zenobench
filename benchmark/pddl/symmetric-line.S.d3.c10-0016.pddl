(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 - aircraft
            person1 person2 person3 person4 person5 person6 person7 person8 person9 person10 person11 person12 - person
            city0 city1 city2 city3 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 4)
         (= (citythreat city2) 0)
         (= (citythreat city3) 0)
         
; city1
         (= (timeTerre city0 city1) 1549)
         (route city0 city1)
         (= (timeTerre city1 city0) 1549)
         (route city1 city0)
         (= (timeTerre city3 city1) 1549)
         (route city3 city1)
         (= (timeTerre city1 city3) 1549)
         (route city1 city3)
         (= (timeTerre city1 city2) 1154)
         (route city1 city2)
         
; city2
         (= (timeTerre city0 city2) 2542)
         (route city0 city2)
         (= (timeTerre city2 city0) 2542)
         (route city2 city0)
         (= (timeTerre city3 city2) 2542)
         (route city3 city2)
         (= (timeTerre city2 city3) 2542)
         (route city2 city3)
         (= (timeTerre city2 city1) 1154)
         (route city2 city1)
         
; plane init
         (at plane1 city0)
         (libre plane1)
         
; person init
         (at person1 city0)
         (at person2 city0)
         (at person3 city0)
         (at person4 city0)
         (at person5 city0)
         (at person6 city0)
         (at person7 city0)
         (at person8 city0)
         (at person9 city0)
         (at person10 city0)
         (at person11 city0)
         (at person12 city0)
         
)
(:goal (and 
         (at person1 city3)
         (at person2 city3)
         (at person3 city3)
         (at person4 city3)
         (at person5 city3)
         (at person6 city3)
         (at person7 city3)
         (at person8 city3)
         (at person9 city3)
         (at person10 city3)
         (at person11 city3)
         (at person12 city3)
         (at plane1 city3)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations : 
; 1549 2542 
; Costs : 
; 4 0 
; Central flights : 
; 0 1154 
; 1154 0 